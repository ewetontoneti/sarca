import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/clock.dart';
import '../../data/user/user_database.dart';
import 'cloud_port.dart';
import 'sync_codec.dart';

typedef SyncResult = ({int pulled, int pushed});

/// Junta o aparelho com a nuvem: busca o que mudou lá (pull), aplica aqui e
/// envia o que mudou aqui (push). Vence quem mudou por último (updated_at).
///
/// Para saber o que já está na nuvem, o aparelho guarda o updated_at de cada
/// registro que enviou ou recebeu ("conhecidos"). Assim, o que veio da nuvem
/// não volta para ela, e um relógio adiantado em outro aparelho não impede
/// este de enviar.
class SyncEngine {
  SyncEngine(
    this._db,
    this._cloud,
    this._prefs,
    this._clock, {
    String prefsPrefix = '',
  }) : _pulledKey = '${prefsPrefix}sync.pulledUntil',
       _knownKey = '${prefsPrefix}sync.known';

  final UserDatabase _db;
  final CloudPort _cloud;
  final SharedPreferences _prefs;
  final Clock _clock;
  final String _pulledKey;
  final String _knownKey;

  static final _epoch = DateTime.utc(1970);

  int get _now => _clock.now().toUtc().millisecondsSinceEpoch;

  static String _id(String kind, String key) => '$kind|$key';

  Map<String, int> _loadKnown() {
    final raw = _prefs.getString(_knownKey);
    if (raw == null) return {};
    return (jsonDecode(raw) as Map<String, dynamic>).map(
      (k, v) => MapEntry(k, (v as num).toInt()),
    );
  }

  Future<void> _saveKnown(Map<String, int> known) =>
      _prefs.setString(_knownKey, jsonEncode(known));

  /// Esquece o que sabe da nuvem (ao sair ou excluir a conta). Na próxima
  /// rodada, tudo o que está no aparelho sobe de novo.
  Future<void> reset() async {
    await _prefs.remove(_pulledKey);
    await _prefs.remove(_knownKey);
  }

  Future<SyncResult> run() async {
    final kinds = {for (final k in syncKinds(_db)) k.kind: k};
    final known = _loadKnown();

    // 1. Pull, página por página.
    var pulled = 0;
    var since = DateTime.tryParse(_prefs.getString(_pulledKey) ?? '') ?? _epoch;
    while (true) {
      final page = await _cloud.pull(since);
      if (page.isEmpty) break;
      await _db.transaction(() => _apply(page, kinds, known));
      pulled += page.length;
      since = page
          .map((r) => r.serverAt!)
          .reduce((a, b) => a.isAfter(b) ? a : b);
      await _saveKnown(known);
      await _prefs.setString(_pulledKey, since.toIso8601String());
    }

    // 2. Push do que a nuvem ainda não tem.
    final out = <CloudRecord>[];
    for (final k in kinds.values) {
      final rows = await _db.select(k.table).get();
      for (final row in rows) {
        final r = k.encode(row.toJson());
        final seen = known[_id(r.kind, r.key)];
        if (seen == null || r.updatedAt > seen) out.add(r);
      }
    }
    final consent = _consentRecord();
    if (consent != null) {
      final seen = known[_id(consent.kind, consent.key)];
      if (seen == null || consent.updatedAt > seen) out.add(consent);
    }
    if (out.isNotEmpty) {
      await _cloud.push(out); // se falhar, nada é dado como enviado
      for (final r in out) {
        known[_id(r.kind, r.key)] = r.updatedAt;
      }
      await _saveKnown(known);
    }
    return (pulled: pulled, pushed: out.length);
  }

  CloudRecord? _consentRecord() {
    final version = _prefs.getInt('consent.version');
    final at = DateTime.tryParse(_prefs.getString('consent.at') ?? '');
    if (version == null || at == null) return null;
    return recordFor('consent', 'v$version', {
      'version': version,
      'at': at.toUtc().toIso8601String(),
    }, at.millisecondsSinceEpoch);
  }

  Future<void> _apply(
    List<CloudRecord> page,
    Map<String, SyncKind> kinds,
    Map<String, int> known,
  ) async {
    // Linhas locais de cada tipo da página, pela chave natural.
    final local = <String, Map<String, Map<String, Object?>>>{};
    for (final kind in page.map((r) => r.kind).toSet()) {
      final k = kinds[kind];
      if (k == null) continue;
      local[kind] = {
        for (final row in await _db.select(k.table).get())
          k.keyOf(row.toJson()): row.toJson(),
      };
    }

    for (final r in page) {
      final id = _id(r.kind, r.key);
      final k = kinds[r.kind];
      if (k == null) {
        // consentimento, ou tipo de uma versão mais nova do app
        known[id] = max(known[id] ?? 0, r.updatedAt);
        continue;
      }
      final mine = local[r.kind]![r.key];
      known[id] = r.updatedAt;
      if (r.kind == 'activity_day' && mine != null) {
        await _mergeDay(k, mine, r);
        continue;
      }
      if (mine != null && r.updatedAt <= k.updatedAtOf(mine)) continue;
      if (mine != null && mine['id'] != null && mine['id'] != r.data['id']) {
        // Mesmo versículo com outro id: fica o id da nuvem.
        await _db.customUpdate(
          'DELETE FROM ${k.table.actualTableName} WHERE id = ?',
          variables: [Variable.withString(mine['id']! as String)],
          updates: {k.table},
          updateKind: UpdateKind.delete,
        );
      }
      await _db
          .into(k.table)
          .insert(k.decode(r.data), mode: InsertMode.insertOrReplace);
      local[r.kind]![r.key] = r.data;
    }
  }

  /// Dia de atividade: junta os tipos dos dois lados. Se a junção tiver algo
  /// que a nuvem não tem, o dia ganha uma hora nova para subir de novo.
  Future<void> _mergeDay(
    SyncKind k,
    Map<String, Object?> mine,
    CloudRecord r,
  ) async {
    final localKinds = (mine['kinds']! as String).split(',').toSet();
    final remoteKinds = (r.data['kinds']! as String).split(',').toSet();
    final union = {...localKinds, ...remoteKinds};
    final localAt = k.updatedAtOf(mine);
    final int updatedAt;
    if (union.length == remoteKinds.length) {
      updatedAt = max(localAt, r.updatedAt);
    } else {
      updatedAt = max(max(localAt, r.updatedAt + 1), _now);
    }
    if (union.length == localKinds.length && updatedAt == localAt) return;
    await _db
        .into(_db.activityDays)
        .insert(
          ActivityDay(
            day: mine['day']! as String,
            kinds: union.join(','),
            updatedAt: updatedAt,
            app: (mine['app'] as String?) ?? 'biblia',
          ),
          mode: InsertMode.insertOrReplace,
        );
  }
}
