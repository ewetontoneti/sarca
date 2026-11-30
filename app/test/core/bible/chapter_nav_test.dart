import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/bible/chapter_nav.dart';

void main() {
  test('limites do cânon', () {
    expect(previousChapter(const ChapterPos(1, 1)), isNull);
    expect(nextChapter(const ChapterPos(66, 22)), isNull);
    expect(nextChapter(const ChapterPos(39, 4)), const ChapterPos(40, 1));
    expect(previousChapter(const ChapterPos(40, 1)), const ChapterPos(39, 4));
    expect(nextChapter(const ChapterPos(19, 150)), const ChapterPos(20, 1));
    expect(nextChapter(const ChapterPos(43, 3)), const ChapterPos(43, 4));
  });

  test('índice global de capítulo ida e volta', () {
    expect(chapterIndex(const ChapterPos(1, 1)), 0);
    expect(chapterIndex(const ChapterPos(66, 22)), 1188);
    expect(chapterAt(1188), const ChapterPos(66, 22));
    for (final i in [0, 49, 50, 500, 928, 929, 1188]) {
      expect(chapterIndex(chapterAt(i)), i);
    }
  });

  test('posição válida', () {
    expect(isValidPos(const ChapterPos(43, 21)), isTrue);
    expect(isValidPos(const ChapterPos(43, 22)), isFalse);
    expect(isValidPos(const ChapterPos(67, 1)), isFalse);
    expect(isValidPos(const ChapterPos(0, 1)), isFalse);
  });
}
