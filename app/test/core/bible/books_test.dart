import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/bible/books.dart';

void main() {
  test('66 livros, 1189 capítulos', () {
    expect(kBooks.length, 66);
    expect(kBooks.fold<int>(0, (s, b) => s + b.chapters), 1189);
    expect(bookByNumber(19).chapters, 150);
    expect(bookByUsfm('JHN')!.name, 'João');
    expect(bookByUsfm('XXX'), isNull);
    expect(bookByNumber(40).isNewTestament, isTrue);
    expect(bookByNumber(39).isNewTestament, isFalse);
  });

  test('números sequenciais, códigos e abreviações únicos', () {
    for (var i = 0; i < kBooks.length; i++) {
      expect(kBooks[i].number, i + 1);
    }
    expect(kBooks.map((b) => b.usfm).toSet().length, 66);
    expect(kBooks.map((b) => b.abbrev).toSet().length, 66);
    expect(kBooks.first.usfm, 'GEN');
    expect(kBooks.last.usfm, 'REV');
  });
}
