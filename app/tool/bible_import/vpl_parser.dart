/// Leitura do formato VPL do ebible.org ("GEN 1:1 texto"), uma linha por versículo.
library;

/// Códigos de livro usados nos arquivos VPL do ebible.org, em ordem canônica
/// (índice + 1 = número do livro). Não são os códigos USFM.
const List<String> kVplCodes = [
  'GEN', 'EXO', 'LEV', 'NUM', 'DEU', 'JOS', 'JDG', 'RUT', '1SA', '2SA', //
  '1KI', '2KI', '1CH', '2CH', 'EZR', 'NEH', 'EST', 'JOB', 'PSA', 'PRO',
  'ECC', 'SOL', 'ISA', 'JER', 'LAM', 'EZE', 'DAN', 'HOS', 'JOE', 'AMO',
  'OBA', 'JON', 'MIC', 'NAH', 'HAB', 'ZEP', 'HAG', 'ZEC', 'MAL', 'MAT',
  'MAR', 'LUK', 'JOH', 'ACT', 'ROM', '1CO', '2CO', 'GAL', 'EPH', 'PHI',
  'COL', '1TH', '2TH', '1TI', '2TI', 'TIT', 'PHM', 'HEB', 'JAM', '1PE',
  '2PE', '1JO', '2JO', '3JO', 'JUD', 'REV',
];

final Map<String, int> _bookOf = {
  for (var i = 0; i < kVplCodes.length; i++) kVplCodes[i]: i + 1,
};

class ParsedVerse {
  const ParsedVerse(
    this.book,
    this.chapter,
    this.verse,
    this.verseEnd,
    this.text,
  );
  final int book, chapter, verse;

  /// Igual a [verse], ou maior quando o texto cobre versículos seguintes.
  final int verseEnd;
  final String text;

  ParsedVerse copyWith({int? verseEnd, String? text}) => ParsedVerse(
    book,
    chapter,
    verse,
    verseEnd ?? this.verseEnd,
    text ?? this.text,
  );

  String get key => '${kVplCodes[book - 1]} $chapter:$verse';
}

/// Correção pontual de digitação no texto de origem (listada em Créditos).
class TextCorrection {
  const TextCorrection(this.book, this.chapter, this.verse, this.from, this.to);
  final int book, chapter, verse;
  final String from, to;
}

final _line = RegExp(r'^(\S+) (\d+):(\d+)(?: (.*))?$');

/// Normalização tipográfica aplicada a todo versículo.
String cleanVerseText(String raw) {
  var t = raw
      .replaceAll('´', '’')
      .replaceAll(RegExp(r'[{}]'), '')
      .replaceAll(RegExp(r'[    ]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ');
  t = t.replaceAllMapped(RegExp(r' ([.,;:!?”’)\]])'), (m) => m[1]!);
  t = t.replaceAllMapped(RegExp(r'([“‘(\[]) '), (m) => m[1]!);
  // Espaço que falta entre a pontuação e a palavra seguinte ("mim.Porém").
  t = t.replaceAllMapped(
    RegExp(r'([A-Za-zÀ-ÿ\])”’])([.?!;:])([A-ZÀ-Ý“‘(\[])'),
    (m) => '${m[1]}${m[2]} ${m[3]}',
  );
  return t.trim();
}

/// Lê um arquivo VPL. Linhas de livros fora dos 66, malformadas ou com texto
/// vazio vão para [onSkipped]. Uma lacuna na numeração (ex.: 18 e depois 20)
/// faz o versículo anterior cobrir os números que faltam (18-19).
List<ParsedVerse> parseVpl(
  String content, {
  required void Function(String line) onSkipped,
}) {
  final verses = <ParsedVerse>[];
  final empty = <String>{};
  for (final line in content.split(RegExp(r'\r?\n'))) {
    if (line.trim().isEmpty) continue;
    final m = _line.firstMatch(line);
    final book = m == null ? null : _bookOf[m[1]];
    if (m == null || book == null) {
      onSkipped(line);
      continue;
    }
    final chapter = int.parse(m[2]!), verse = int.parse(m[3]!);
    final text = cleanVerseText(m[4] ?? '');
    if (text.isEmpty) {
      empty.add('$book:$chapter:$verse');
      onSkipped(line);
      continue;
    }
    verses.add(ParsedVerse(book, chapter, verse, verse, text));
  }
  return _fillGaps(verses, empty);
}

List<ParsedVerse> _fillGaps(List<ParsedVerse> verses, Set<String> empty) {
  final out = List<ParsedVerse>.of(verses);
  for (var i = 0; i < out.length - 1; i++) {
    final a = out[i], b = out[i + 1];
    if (a.book != b.book || a.chapter != b.chapter) continue;
    var end = a.verse;
    while (end + 1 < b.verse &&
        !empty.contains('${a.book}:${a.chapter}:${end + 1}')) {
      end++;
    }
    if (end != a.verse) out[i] = a.copyWith(verseEnd: end);
  }
  return out;
}

/// Aplica correções pontuais. Lança [StateError] se o versículo ou o trecho
/// não existir, para que uma fonte nova não pule a correção em silêncio.
List<ParsedVerse> applyCorrections(
  List<ParsedVerse> verses,
  List<TextCorrection> fixes,
) {
  final out = List<ParsedVerse>.of(verses);
  for (final f in fixes) {
    final i = out.indexWhere(
      (v) => v.book == f.book && v.chapter == f.chapter && v.verse == f.verse,
    );
    if (i < 0 || !out[i].text.contains(f.from)) {
      throw StateError(
        'Correção não aplicável: ${f.book} ${f.chapter}:${f.verse} "${f.from}"',
      );
    }
    out[i] = out[i].copyWith(text: out[i].text.replaceFirst(f.from, f.to));
  }
  return out;
}
