import 'dart:convert';

import '../../core/bible/bible_ref.dart';
import '../../core/content/devotional.dart';

const _devotionalsFile = 'assets/content/pt/devocionais.json';
const _versesFile = 'assets/content/pt/versiculos_do_dia.json';

/// Conteúdo editorial embutido no app (funciona sem internet). Lê os JSON
/// uma vez e guarda em memória.
class ContentRepository {
  ContentRepository(this._load);
  final Future<String> Function(String key) _load;

  Future<Map<String, Object?>>? _devotionals;
  Future<Map<String, Object?>>? _verses;

  Future<Map<String, Object?>> _json(String key) async =>
      (jsonDecode(await _load(key)) as Map).cast<String, Object?>();

  /// Devocional do dia [dayKey] ('MM-DD'), ou null se o dia não tem texto.
  Future<Devotional?> devotional(String dayKey) async {
    final all = await (_devotionals ??= _json(_devotionalsFile));
    final raw = all[dayKey];
    return raw == null
        ? null
        : Devotional.fromJson((raw as Map).cast<String, Object?>());
  }

  /// Referência do versículo do dia [dayKey] ('MM-DD').
  Future<BibleRef> verseOfDay(String dayKey) async {
    final all = await (_verses ??= _json(_versesFile));
    final ref = parseReference(all[dayKey]! as String);
    if (ref == null) throw StateError('referência inválida em $dayKey');
    return ref;
  }
}
