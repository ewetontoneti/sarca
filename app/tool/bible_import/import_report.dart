import 'package:sarca/core/bible/books.dart';

import 'vpl_parser.dart';

class ImportReport {
  const ImportReport(this.missingBooks, this.missingChapters, this.verseCount);

  /// Códigos USFM dos livros sem nenhum versículo.
  final List<String> missingBooks;

  /// "USFM capítulo" dos capítulos sem versículo, em livros presentes.
  final List<String> missingChapters;
  final int verseCount;

  bool get isComplete => missingBooks.isEmpty && missingChapters.isEmpty;
}

ImportReport checkCompleteness(List<ParsedVerse> verses) {
  final present = <int, Set<int>>{};
  for (final v in verses) {
    present.putIfAbsent(v.book, () => {}).add(v.chapter);
  }
  final missingBooks = <String>[];
  final missingChapters = <String>[];
  for (final b in kBooks) {
    final chs = present[b.number];
    if (chs == null) {
      missingBooks.add(b.usfm);
      continue;
    }
    for (var c = 1; c <= b.chapters; c++) {
      if (!chs.contains(c)) missingChapters.add('${b.usfm} $c');
    }
  }
  return ImportReport(missingBooks, missingChapters, verses.length);
}
