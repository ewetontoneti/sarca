import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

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
    this.userId,
  }) : _pulledKey = '${prefsPrefix}sync.pulledUntil',
       _knownKey = '${prefsPrefix}sync.known',
       _userKey = '${prefsPrefix}sync.userId';

  /// Conta de quem está logado. Se mudar (outra conta, ou a mesma pessoa
  /// numa conta recriada depois de excluída), o estado é zerado e tudo o que
  /// há no aparelho sobe de novo.
  final String? userId;

  final UserDatabase _db;
  final CloudPort _cloud;
  final SharedPreferences _prefs;
  final Clock _clock;
  final String _pulledKey;
  final String _knownKey;
  final String _userKey;

  /// Cada rodada volta este tanto na busca: uma gravação de outro aparelho
  /// que terminou depois pode ter carimbo um pouco mais antigo.
  static const _overlap = Duration(seconds: 30);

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
    await _prefs.remove(_userKey);
  }

  Future<SyncResult> run() async {
    if (userId != null && _prefs.getString(_userKey) != userId) {
      await reset();
      await _prefs.setString(_userKey, userId!);
    }
    final kinds = {for (final k in syncKinds(_db)) k.kind: k};
    final known = _loadKnown();

    // 1. Pull, página por página, pelo cursor (carimbo, tipo, chave).
    var pulled = 0;
    final saved = DateTime.tryParse(_prefs.getString(_pulledKey) ?? '');
    PullCursor after = (
      at: saved == null ? _epoch : saved.subtract(_overlap),
      kind: '',
      key: '',
    );
    while (true) {
      final page = await _cloud.pull(after);
      if (page.isEmpty) break;
      await _db.transaction(() => _apply(page, kinds, known));
      pulled += page.length;
      after = cursorOf(page.last);
      await _saveKnown(known);
      await _prefs.setString(_pulledKey, after.at.toIso8601String());
    }
    await _db.transaction(_mergePlans);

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

  /// O mesmo plano ativo duas vezes (começado em dois aparelhos): fica a
  /// inscrição mais antiga, com os dias concluídos das duas. Todos os
  /// aparelhos escolhem a mesma, então chegam ao mesmo resultado.
  Future<void> _mergePlans() async {
    final active = await (_db.select(
      _db.planEnrollments,
    )..where((e) => e.deletedAt.isNull())).get();
    final byPlan = <String, List<PlanEnrollment>>{};
    for (final e in active) {
      byPlan.putIfAbsent(e.planId, () => []).add(e);
    }
    final now = _now;
    for (final list in byPlan.values.where((l) => l.length > 1)) {
      list.sort((a, b) {
        final c = a.createdAt.compareTo(b.createdAt);
        return c != 0 ? c : a.id.compareTo(b.id);
      });
      final keep = list.first;
      final days = _db.planDayCompletions;
      final kept = {
        for (final d in await (_db.select(
          days,
        )..where((d) => d.enrollmentId.equals(keep.id))).get())
          d.day: d,
      };
      for (final other in list.skip(1)) {
        final moving =
            await (_db.select(days)..where(
                  (d) => d.enrollmentId.equals(other.id) & d.deletedAt.isNull(),
                ))
                .get();
        for (final d in moving) {
          final mine = kept[d.day];
          if (mine == null) {
            final row = PlanDayCompletion(
              id: const Uuid().v4(),
              enrollmentId: keep.id,
              day: d.day,
              createdAt: d.createdAt,
              updatedAt: now,
              app: d.app,
            );
            await _db.into(days).insert(row);
            kept[d.day] = row;
          } else if (mine.deletedAt != null) {
            await (_db.update(days)..where((x) => x.id.equals(mine.id))).write(
              PlanDayCompletionsCompanion(
                deletedAt: const Value(null),
                updatedAt: Value(now),
              ),
            );
          }
          await (_db.update(days)..where((x) => x.id.equals(d.id))).write(
            PlanDayCompletionsCompanion(
              deletedAt: Value(now),
              updatedAt: Value(now),
            ),
          );
        }
        await (_db.update(
          _db.planEnrollments,
        )..where((e) => e.id.equals(other.id))).write(
          PlanEnrollmentsCompanion(
            deletedAt: Value(now),
            updatedAt: Value(now),
          ),
        );
      }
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
