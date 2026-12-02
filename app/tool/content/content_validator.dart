import 'package:sarca/core/bible/bible_ref.dart';
import 'package:sarca/core/content/content_day.dart';
import 'package:sarca/core/content/context_note.dart';
import 'package:sarca/core/content/devotional.dart';
import 'package:sarca/core/content/special_days.dart';
import 'package:sarca/core/content/spurgeon_reading.dart';
import 'package:sarca/core/content/topical_plan.dart';

import '../bible_import/vpl_parser.dart' show cleanVerseText;

/// Bloco do banco que COBRE o versículo pedido (um combinado 18-19 cobre o
/// 19), com o número inicial do bloco; null se não existir.
typedef VerseLookup =
    ({int verse, String text})? Function(
      String translation,
      int book,
      int chapter,
      int verse,
    );

class ContentError {
  const ContentError(this.where, this.message);
  final String where;
  final String message;

  @override
  String toString() => '$where: $message';
}

const _translations = {'blivre': 'BLIVRE', 'nbv': 'NBV'};
final _keyPattern = RegExp(r'^\d\d-\d\d$');
final _banned = RegExp(
  r'(?<!\p{L})rez[aeioáé]\p{L}*',
  caseSensitive: false,
  unicode: true,
);
final _voce = RegExp(
  r'(?<!\p{L})vocês?(?!\p{L})',
  caseSensitive: false,
  unicode: true,
);
// Referências citadas entre parênteses, ex.: "(Rm 8:28)" ou "(1 Jo 4:8-10)".
final _inlineRef = RegExp(
  r'\(([1-3]?\s*\p{L}+\.?\s*\d+\s*[:.]\s*\d+(?:\s*-\s*\d+)?)\)',
  unicode: true,
);
// Intervalo que atravessa capítulos, ex.: "Mt 5:1-7:29".
final _crossChapter = RegExp(r'\d+\s*:\s*\d+\s*-\s*\d+\s*:');
final _footnoteMark = RegExp(r'\[(\d+)\]');
final _kebab = RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$');

/// Normalização para comparar citações: a mesma limpeza da importação da
/// Bíblia, com aspas curvas virando retas.
String normalizeQuote(String s) {
  final straight = s
      .replaceAll(RegExp('[“”]'), '"')
      .replaceAll(RegExp('[‘’]'), "'");
  return cleanVerseText(
    straight,
  ).replaceAllMapped(RegExp(r''' ([.,;:!?"')\]])'''), (m) => m[1]!);
}

/// Palavras dos textos (separadas por espaço).
int wordCount(Iterable<String> texts) => texts
    .expand((p) => p.split(RegExp(r'\s+')))
    .where((w) => w.isNotEmpty)
    .length;

/// Confere todo o conteúdo editorial. Lista vazia = pode gerar o app.
/// [requireAll] exige o conteúdo completo do lançamento: 366 devocionais, os
/// 4 especiais e o Spurgeon dos 366 dias.
List<ContentError> validateContent({
  required Map<String, Object?> devotionals,
  required Map<String, Object?> versesOfDay,
  required VerseLookup lookup,
  bool requireAllDevotionals = false,
  Map<String, Object?> specialDevotionals = const {},
  Map<String, Object?> spurgeon = const {},
  List<Object?> topicalPlans = const [],
  Map<String, Object?> contextNotes = const {},
  bool requireAll = false,
}) {
  final errors = <ContentError>[];
  final valid = allContentDayKeys().toSet();

  /// Blocos do intervalo citado (sem repetir), ou null + erro se faltar algo.
  /// Com [allowChapter], "Sl 23" (capítulo inteiro) também vale.
  List<({int verse, String text})>? blocks(
    String where,
    String refText,
    String translation, {
    bool allowChapter = false,
  }) {
    if (_crossChapter.hasMatch(refText)) {
      errors.add(
        ContentError(where, 'intervalo entre capítulos não é aceito: $refText'),
      );
      return null;
    }
    final ref = parseReference(refText);
    final start = ref?.verseStart;
    if (ref == null || (start == null && !allowChapter)) {
      errors.add(ContentError(where, 'referência não reconhecida: $refText'));
      return null;
    }
    if (start == null) {
      final b = lookup(translation, ref.book, ref.chapter, 1);
      if (b == null) {
        errors.add(ContentError(where, 'referência não existe: $refText'));
        return null;
      }
      return [b];
    }
    final end = ref.verseEnd ?? start;
    final found = <({int verse, String text})>[];
    for (var v = start; v <= end; v++) {
      final b = lookup(translation, ref.book, ref.chapter, v);
      if (b == null) {
        errors.add(ContentError(where, 'referência não existe: $refText'));
        return null;
      }
      if (found.isEmpty || found.last.verse != b.verse) found.add(b);
    }
    return found;
  }

  /// Citação literal de [refText] em [translation]; a referência precisa
  /// existir também na BLIVRE. Com [excerpt], basta ser um trecho exato do
  /// texto (Spurgeon cita só parte do versículo).
  void quote(
    String where,
    String refText,
    String translation,
    String text, {
    bool excerpt = false,
  }) {
    final short = _translations[translation];
    if (short == null) {
      errors.add(ContentError(where, 'tradução desconhecida: $translation'));
      return;
    }
    if (translation != 'blivre') blocks(where, refText, 'blivre');
    final found = blocks(where, refText, translation);
    if (found == null) return;
    final expected = normalizeQuote(found.map((b) => b.text).join(' '));
    final quoted = normalizeQuote(text);
    final ok = excerpt
        ? quoted.isNotEmpty && expected.contains(quoted)
        : quoted == expected;
    if (!ok) {
      errors.add(
        ContentError(
          where,
          excerpt
              ? 'citação não é trecho de $short $refText: "$expected"'
              : 'citação não bate com $short $refText: esperado "$expected"',
        ),
      );
    }
  }

  void banned(String where, Iterable<String> texts) {
    for (final text in texts) {
      final m = _banned.firstMatch(text);
      if (m != null) {
        errors.add(
          ContentError(where, 'palavra proibida "${m[0]}" (use orar)'),
        );
      }
    }
  }

  void inlineRefs(String where, Iterable<String> texts) {
    for (final text in texts) {
      for (final m in _inlineRef.allMatches(text)) {
        blocks(where, m[1]!, 'blivre');
      }
    }
  }

  void wordRange(
    String where,
    String what,
    Iterable<String> texts,
    int min,
    int max,
  ) {
    final n = wordCount(texts);
    if (n < min || n > max) {
      errors.add(ContentError(where, '$what com $n palavras ($min a $max)'));
    }
  }

  // Versículo do dia: 366 chaves, todas existentes na BLIVRE.
  for (final k in valid) {
    if (!versesOfDay.containsKey(k)) {
      errors.add(ContentError('versiculos_do_dia.json', 'falta o dia $k'));
    }
  }
  versesOfDay.forEach((k, v) {
    final where = 'versiculos_do_dia.json $k';
    if (!valid.contains(k)) {
      errors.add(ContentError(where, 'chave inválida (use MM-DD)'));
    } else if (v is! String) {
      errors.add(ContentError(where, 'referência deve ser texto'));
    } else {
      blocks(where, v, 'blivre');
    }
  });

  // Devocionais (do ano e especiais). Versículo-chave e título não se
  // repetem em lugar nenhum.
  final keyVerseAt = <String, String>{};
  final titleAt = <String, String>{};
  void devotional(String where, Object? raw) {
    final Devotional d;
    try {
      d = Devotional.fromJson((raw! as Map).cast<String, Object?>());
    } catch (e) {
      errors.add(ContentError(where, 'formato inválido: $e'));
      return;
    }
    quote(where, d.verse.ref, d.verse.translation, d.verse.text);
    final refKey = parseReference(d.verse.ref)?.toString() ?? d.verse.ref;
    final sameVerse = keyVerseAt[refKey];
    if (sameVerse != null) {
      errors.add(
        ContentError(
          where,
          'versículo-chave ${d.verse.ref} repetido (já usado em $sameVerse)',
        ),
      );
    } else {
      keyVerseAt[refKey] = where;
    }
    final title = d.title.trim().toLowerCase();
    final sameTitle = titleAt[title];
    if (sameTitle != null) {
      errors.add(
        ContentError(where, 'título "${d.title}" repetido ($sameTitle)'),
      );
    } else if (title.isNotEmpty) {
      titleAt[title] = where;
    }
    for (final (name, text) in [
      ('título', d.title),
      ('aplicação', d.application),
      ('oração', d.prayer),
    ]) {
      if (text.trim().isEmpty) errors.add(ContentError(where, '$name vazio'));
    }
    banned(where, [
      d.title,
      d.verse.text,
      ...d.body,
      d.application,
      d.prayer,
    ]);
    if (_voce.hasMatch(d.prayer)) {
      errors.add(
        ContentError(where, 'oração trata Deus por "você" (use tu ou Senhor)'),
      );
    }
    wordRange(where, 'reflexão', d.body, 150, 250);
    inlineRefs(where, [...d.body, d.application, d.prayer]);
  }

  if (requireAllDevotionals || requireAll) {
    for (final k in valid) {
      if (!devotionals.containsKey(k)) {
        errors.add(ContentError('devocionais.json', 'falta o dia $k'));
      }
    }
  }
  for (final k in devotionals.keys.toList()..sort()) {
    final where = 'devocionais.json $k';
    if (!_keyPattern.hasMatch(k) || !valid.contains(k)) {
      errors.add(ContentError(where, 'chave inválida (use MM-DD)'));
      continue;
    }
    devotional(where, devotionals[k]);
  }

  // Devocionais especiais (datas móveis).
  if (requireAll) {
    for (final k in kSpecialDays) {
      if (!specialDevotionals.containsKey(k)) {
        errors.add(ContentError('devocionais_especiais.json', 'falta $k'));
      }
    }
  }
  specialDevotionals.forEach((k, raw) {
    final where = 'devocionais_especiais.json $k';
    if (!kSpecialDays.contains(k)) {
      errors.add(
        ContentError(where, 'chave inválida (use ${kSpecialDays.join(', ')})'),
      );
      return;
    }
    devotional(where, raw);
  });

  // Spurgeon: manhã e noite de cada dia.
  if (requireAll) {
    for (final k in valid) {
      if (!spurgeon.containsKey(k)) {
        errors.add(ContentError('spurgeon.json', 'falta o dia $k'));
      }
    }
  }
  spurgeon.forEach((k, raw) {
    final where = 'spurgeon.json $k';
    if (!valid.contains(k)) {
      errors.add(ContentError(where, 'chave inválida (use MM-DD)'));
      return;
    }
    final SpurgeonDay day;
    try {
      day = SpurgeonDay.fromJson((raw! as Map).cast<String, Object?>());
    } catch (e) {
      errors.add(ContentError(where, 'formato inválido: $e'));
      return;
    }
    for (final (part, r) in [('manhã', day.morning), ('noite', day.evening)]) {
      final at = '$where $part';
      quote(at, r.ref, r.translation, r.verseText, excerpt: true);
      final used = {
        for (final p in r.body)
          for (final m in _footnoteMark.allMatches(p)) m[1]!,
      };
      final declared = {for (final n in r.notes) n.mark};
      for (final m in used.difference(declared)) {
        errors.add(ContentError(at, '[$m] sem nota de rodapé'));
      }
      for (final m in declared.difference(used)) {
        errors.add(ContentError(at, 'nota $m não é usada no texto'));
      }
      wordRange(at, 'leitura', r.body, 200, 700);
      banned(at, [r.verseText, ...r.body, ...r.notes.map((n) => n.text)]);
      inlineRefs(at, [...r.body, ...r.notes.map((n) => n.text)]);
    }
  });

  // Planos temáticos.
  final planIds = <String>{};
  for (var i = 0; i < topicalPlans.length; i++) {
    final TopicalPlan plan;
    try {
      plan = TopicalPlan.fromJson(
        (topicalPlans[i]! as Map).cast<String, Object?>(),
      );
    } catch (e) {
      errors.add(
        ContentError('planos_tematicos.json #${i + 1}', 'formato inválido: $e'),
      );
      continue;
    }
    final where = 'planos_tematicos.json ${plan.id}';
    if (!_kebab.hasMatch(plan.id)) {
      errors.add(ContentError(where, 'id deve ser kebab-case'));
    }
    if (!planIds.add(plan.id)) {
      errors.add(ContentError(where, 'id repetido'));
    }
    if (plan.title.trim().isEmpty) {
      errors.add(ContentError(where, 'título vazio'));
    }
    if (plan.days.length < 5 || plan.days.length > 31) {
      errors.add(
        ContentError(where, 'plano com ${plan.days.length} dias (5 a 31)'),
      );
    }
    wordRange(where, 'introdução', [plan.intro], 40, 120);
    for (var d = 0; d < plan.days.length; d++) {
      final day = plan.days[d];
      final at = '$where dia ${d + 1}';
      if (day.refs.isEmpty || day.refs.length > 4) {
        errors.add(
          ContentError(at, 'dia com ${day.refs.length} passagens (1 a 4)'),
        );
      }
      for (final r in day.refs) {
        blocks(at, r, 'blivre', allowChapter: true);
      }
    }
    banned(where, [
      plan.title,
      plan.intro,
      for (final d in plan.days) ?d.thought,
    ]);
  }

  // Notas de contexto.
  for (final n in ContextNote.allFromJson(contextNotes)) {
    final where = 'notas_contexto.json ${n.ref}';
    blocks(where, n.ref, 'blivre');
    wordRange(where, 'nota', [n.text], 30, 90);
    banned(where, [n.text]);
    inlineRefs(where, [n.text]);
  }
  return errors;
}
