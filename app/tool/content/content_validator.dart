import 'package:sarca/core/bible/bible_ref.dart';
import 'package:sarca/core/content/content_day.dart';
import 'package:sarca/core/content/devotional.dart';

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

/// Confere todo o conteúdo editorial. Lista vazia = pode gerar o app.
List<ContentError> validateContent({
  required Map<String, Object?> devotionals,
  required Map<String, Object?> versesOfDay,
  required VerseLookup lookup,
  bool requireAllDevotionals = false,
}) {
  final errors = <ContentError>[];
  final valid = allContentDayKeys().toSet();

  /// Blocos do intervalo citado (sem repetir), ou null + erro se faltar algo.
  List<({int verse, String text})>? blocks(
    String where,
    String refText,
    String translation,
  ) {
    final ref = parseReference(refText);
    final start = ref?.verseStart;
    if (ref == null || start == null) {
      errors.add(ContentError(where, 'referência não reconhecida: $refText'));
      return null;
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

  // Devocionais.
  if (requireAllDevotionals) {
    for (final k in valid) {
      if (!devotionals.containsKey(k)) {
        errors.add(ContentError('devocionais.json', 'falta o dia $k'));
      }
    }
  }
  devotionals.forEach((k, raw) {
    final where = 'devocionais.json $k';
    if (!_keyPattern.hasMatch(k) || !valid.contains(k)) {
      errors.add(ContentError(where, 'chave inválida (use MM-DD)'));
      return;
    }
    final Devotional d;
    try {
      d = Devotional.fromJson((raw! as Map).cast<String, Object?>());
    } catch (e) {
      errors.add(ContentError(where, 'formato inválido: $e'));
      return;
    }
    final short = _translations[d.verse.translation];
    if (short == null) {
      errors.add(
        ContentError(where, 'tradução desconhecida: ${d.verse.translation}'),
      );
    } else {
      // A referência precisa existir na BLIVRE (regra a) e na tradução citada.
      if (d.verse.translation != 'blivre') blocks(where, d.verse.ref, 'blivre');
      final found = blocks(where, d.verse.ref, d.verse.translation);
      if (found != null) {
        final expected = normalizeQuote(found.map((b) => b.text).join(' '));
        if (normalizeQuote(d.verse.text) != expected) {
          errors.add(
            ContentError(
              where,
              'citação não bate com $short ${d.verse.ref}: '
              'esperado "$expected"',
            ),
          );
        }
      }
    }
    for (final (name, text) in [
      ('título', d.title),
      ('aplicação', d.application),
      ('oração', d.prayer),
    ]) {
      if (text.trim().isEmpty) errors.add(ContentError(where, '$name vazio'));
    }
    for (final text in [
      d.title,
      d.verse.text,
      ...d.body,
      d.application,
      d.prayer,
    ]) {
      final m = _banned.firstMatch(text);
      if (m != null) {
        errors.add(
          ContentError(where, 'palavra proibida "${m[0]}" (use orar)'),
        );
      }
    }
    if (_voce.hasMatch(d.prayer)) {
      errors.add(
        ContentError(where, 'oração trata Deus por "você" (use tu ou Senhor)'),
      );
    }
    final words = d.body
        .expand((p) => p.split(RegExp(r'\s+')))
        .where((w) => w.isNotEmpty)
        .length;
    if (words < 150 || words > 250) {
      errors.add(
        ContentError(where, 'reflexão com $words palavras (150 a 250)'),
      );
    }
    for (final text in [...d.body, d.application, d.prayer]) {
      for (final m in _inlineRef.allMatches(text)) {
        blocks(where, m[1]!, 'blivre');
      }
    }
  });
  return errors;
}
