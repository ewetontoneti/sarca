import 'dart:convert';

import '../../core/bible/bible_ref.dart';
import '../../core/content/devotional.dart';
import '../../core/content/special_days.dart';
import '../../core/content/spurgeon_reading.dart';
import '../../core/content/topical_plan.dart';

const _devotionalsFile = 'assets/content/pt/devocionais.json';
const _versesFile = 'assets/content/pt/versiculos_do_dia.json';
const _specialsFile = 'assets/content/pt/devocionais_especiais.json';
const _spurgeonFile = 'assets/content/pt/spurgeon.json';
const _notesFile = 'assets/content/pt/notas_contexto.json';
const _topicalFile = 'assets/content/pt/planos_tematicos.json';

/// Conteúdo editorial embutido no app (funciona sem internet). Lê os JSON
/// uma vez e guarda em memória.
class ContentRepository {
  ContentRepository(this._load);
  final Future<String> Function(String key) _load;

  Future<Map<String, Object?>>? _devotionals;
  Future<Map<String, Object?>>? _verses;
  Future<Map<String, Object?>>? _specials;
  Future<Map<String, Object?>>? _spurgeon;
  Future<Map<(int, int, int), String>>? _notes;
  Future<List<TopicalPlan>>? _topical;

  Future<Map<String, Object?>> _json(String key) async =>
      (jsonDecode(await _load(key)) as Map).cast<String, Object?>();

  /// Devocional da data [dayKey] ('AAAA-MM-DD'). Na Sexta-feira Santa, na
  /// Páscoa, no Dia das Mães e no Dia dos Pais vem o devocional especial;
  /// nos outros dias, o do 'MM-DD'. Null se o dia não tem texto.
  Future<Devotional?> devotional(String dayKey) async {
    final special = specialDayFor(DateTime.parse(dayKey));
    if (special != null) {
      final specials = await (_specials ??= _json(
        _specialsFile,
      ).catchError((Object _) => <String, Object?>{}));
      final raw = specials[special];
      if (raw != null) return _parse(raw);
    }
    final all = await (_devotionals ??= _json(_devotionalsFile));
    final raw = all[dayKey.substring(5)];
    return raw == null ? null : _parse(raw);
  }

  static Devotional _parse(Object raw) =>
      Devotional.fromJson((raw as Map).cast<String, Object?>());

  /// "Manhã e Noite" de Spurgeon do dia [dayKey] ('AAAA-MM-DD'), pela data
  /// do ano ('MM-DD'; inclui 29/02). Null se o dia não tem leitura.
  Future<SpurgeonDay?> spurgeon(String dayKey) async {
    final all = await (_spurgeon ??= _json(_spurgeonFile));
    final raw = all[dayKey.substring(5)];
    return raw == null
        ? null
        : SpurgeonDay.fromJson((raw as Map).cast<String, Object?>());
  }

  /// Nota curta de contexto do versículo, ou null se ele não tem nota.
  Future<String?> contextNote(int book, int chapter, int verse) async {
    final notes = await (_notes ??= _json(_notesFile).then(
      (all) => {
        for (final e in all.entries)
          if (parseReference(e.key) case final r?)
            (r.book, r.chapter, r.verseStart ?? 0): e.value! as String,
      },
    ));
    return notes[(book, chapter, verse)];
  }

  /// Os planos por tema, na ordem do arquivo.
  Future<List<TopicalPlan>> topicalPlans() =>
      _topical ??= _load(_topicalFile).then(
        (text) => [
          for (final p in jsonDecode(text) as List)
            TopicalPlan.fromJson((p as Map).cast<String, Object?>()),
        ],
      );

  /// Referência do versículo do dia [dayKey] ('MM-DD').
  Future<BibleRef> verseOfDay(String dayKey) async {
    final all = await (_verses ??= _json(_versesFile));
    final ref = parseReference(all[dayKey]! as String);
    if (ref == null) throw StateError('referência inválida em $dayKey');
    return ref;
  }
}
