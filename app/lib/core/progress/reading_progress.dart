import '../bible/books.dart';
import '../bible/chapter_nav.dart';

/// Fração da Bíblia lida (0..1), pelos capítulos concluídos.
double percentRead(Set<int> readChapterIndexes) =>
    readChapterIndexes.length / kTotalChapters;

/// Se todos os capítulos dos [books] foram lidos.
bool readAll(Set<int> readChapterIndexes, Iterable<int> books) {
  for (final b in books) {
    for (var c = 1; c <= bookByNumber(b).chapters; c++) {
      if (!readChapterIndexes.contains(chapterIndex(ChapterPos(b, c)))) {
        return false;
      }
    }
  }
  return true;
}
