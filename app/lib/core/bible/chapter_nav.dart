import 'books.dart';

/// Posição de um capítulo: livro 1..66 e capítulo 1..N.
class ChapterPos {
  const ChapterPos(this.book, this.chapter);
  final int book;
  final int chapter;

  @override
  bool operator ==(Object other) =>
      other is ChapterPos && other.book == book && other.chapter == chapter;

  @override
  int get hashCode => Object.hash(book, chapter);

  @override
  String toString() => 'ChapterPos($book, $chapter)';
}

/// Total de capítulos da Bíblia (66 livros).
const int kTotalChapters = 1189;

final List<int> _offsets = () {
  final o = <int>[];
  var acc = 0;
  for (final b in kBooks) {
    o.add(acc);
    acc += b.chapters;
  }
  return o;
}();

bool isValidPos(ChapterPos p) =>
    p.book >= 1 &&
    p.book <= kBooks.length &&
    p.chapter >= 1 &&
    p.chapter <= bookByNumber(p.book).chapters;

/// Índice global 0..1188 de um capítulo, em ordem canônica.
int chapterIndex(ChapterPos p) => _offsets[p.book - 1] + p.chapter - 1;

/// Inverso de [chapterIndex].
ChapterPos chapterAt(int index) {
  RangeError.checkValueInInterval(index, 0, kTotalChapters - 1, 'index');
  var lo = 0, hi = _offsets.length - 1;
  while (lo < hi) {
    final mid = (lo + hi + 1) ~/ 2;
    if (_offsets[mid] <= index) {
      lo = mid;
    } else {
      hi = mid - 1;
    }
  }
  return ChapterPos(lo + 1, index - _offsets[lo] + 1);
}

ChapterPos? nextChapter(ChapterPos p) {
  final i = chapterIndex(p);
  return i + 1 < kTotalChapters ? chapterAt(i + 1) : null;
}

ChapterPos? previousChapter(ChapterPos p) {
  final i = chapterIndex(p);
  return i > 0 ? chapterAt(i - 1) : null;
}
