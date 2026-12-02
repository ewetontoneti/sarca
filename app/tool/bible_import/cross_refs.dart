// Referências cruzadas do OpenBible.info (CC BY 4.0).
// Fonte: https://a.openbible.info/data/cross-references.zip
// Linhas: "Gen.1.1<TAB>John.1.1<TAB>334" ou "...<TAB>Ps.33.6-Ps.33.9<TAB>61".

/// Livros na notação OSIS usada pelo OpenBible, na ordem do app (1 a 66).
const _osis = [
  'Gen', 'Exod', 'Lev', 'Num', 'Deut', 'Josh', 'Judg', 'Ruth', '1Sam', //
  '2Sam', '1Kgs', '2Kgs', '1Chr', '2Chr', 'Ezra', 'Neh', 'Esth', 'Job',
  'Ps', 'Prov', 'Eccl', 'Song', 'Isa', 'Jer', 'Lam', 'Ezek', 'Dan', 'Hos',
  'Joel', 'Amos', 'Obad', 'Jonah', 'Mic', 'Nah', 'Hab', 'Zeph', 'Hag',
  'Zech', 'Mal', 'Matt', 'Mark', 'Luke', 'John', 'Acts', 'Rom', '1Cor',
  '2Cor', 'Gal', 'Eph', 'Phil', 'Col', '1Thess', '2Thess', '1Tim', '2Tim',
  'Titus', 'Phlm', 'Heb', 'Jas', '1Pet', '2Pet', '1John', '2John', '3John',
  'Jude', 'Rev',
];

final _bookNumber = {for (var i = 0; i < _osis.length; i++) _osis[i]: i + 1};

/// Uma referência cruzada: do versículo (book, chapter, verse) para o trecho
/// (toBook, toChapter, toStart..toEnd). [rank] é 1 para a mais votada.
class CrossRef {
  const CrossRef(
    this.book,
    this.chapter,
    this.verse,
    this.toBook,
    this.toChapter,
    this.toStart,
    this.toEnd,
    this.votes,
    this.rank,
  );
  final int book, chapter, verse, toBook, toChapter, toStart, toEnd;
  final int votes, rank;

  @override
  String toString() =>
      'CrossRef($book:$chapter:$verse -> $toBook:$toChapter:$toStart-$toEnd '
      '$votes #$rank)';
}

(int, int, int)? _verse(String osis) {
  final p = osis.split('.');
  if (p.length != 3) return null;
  final b = _bookNumber[p[0]];
  final c = int.tryParse(p[1]);
  final v = int.tryParse(p[2]);
  if (b == null || c == null || v == null) return null;
  return (b, c, v);
}

/// Lê o arquivo do OpenBible e filtra: só [minVotes] votos ou mais, até
/// [maxPerVerse] por versículo (os mais votados primeiro). Um alvo em
/// intervalo que atravessa capítulos fica só com o primeiro versículo.
/// [exists] diz se um versículo existe na tradução do app; origem ou alvo
/// inexistente é descartado.
List<CrossRef> parseCrossRefs(
  String text, {
  int minVotes = 5,
  int maxPerVerse = 8,
  bool Function(int book, int chapter, int verse)? exists,
}) {
  final ok = exists ?? (_, _, _) => true;
  final byFrom = <(int, int, int), List<(int, int, int, int, int)>>{};
  for (final line in text.split('\n')) {
    final cols = line.trim().split('\t');
    if (cols.length != 3) continue;
    final votes = int.tryParse(cols[2]);
    if (votes == null || votes < minVotes) continue;
    final from = _verse(cols[0]);
    if (from == null || !ok(from.$1, from.$2, from.$3)) continue;
    final range = cols[1].split('-');
    final start = _verse(range[0]);
    if (start == null) continue;
    var end = start.$3;
    if (range.length == 2) {
      final e = _verse(range[1]);
      if (e != null && e.$1 == start.$1 && e.$2 == start.$2 && e.$3 > end) {
        end = e.$3;
      }
    }
    if (!ok(start.$1, start.$2, start.$3)) continue;
    while (end > start.$3 && !ok(start.$1, start.$2, end)) {
      end--;
    }
    (byFrom[from] ??= []).add((start.$1, start.$2, start.$3, end, votes));
  }

  final keys = byFrom.keys.toList()
    ..sort((a, b) {
      final c = a.$1.compareTo(b.$1);
      if (c != 0) return c;
      final d = a.$2.compareTo(b.$2);
      return d != 0 ? d : a.$3.compareTo(b.$3);
    });
  return [
    for (final from in keys)
      ...() {
        final list = byFrom[from]!
          ..sort((a, b) {
            final c = b.$5.compareTo(a.$5);
            if (c != 0) return c;
            final d = a.$1.compareTo(b.$1);
            if (d != 0) return d;
            final e = a.$2.compareTo(b.$2);
            return e != 0 ? e : a.$3.compareTo(b.$3);
          });
        return [
          for (var i = 0; i < list.length && i < maxPerVerse; i++)
            CrossRef(
              from.$1,
              from.$2,
              from.$3,
              list[i].$1,
              list[i].$2,
              list[i].$3,
              list[i].$4,
              list[i].$5,
              i + 1,
            ),
        ];
      }(),
  ];
}
