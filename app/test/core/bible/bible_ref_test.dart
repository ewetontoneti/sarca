import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/bible/bible_ref.dart';

void main() {
  test('formatos aceitos', () {
    expect(parseReference('Jo 3:16'), const BibleRef(43, 3, 16, 16));
    expect(parseReference('joão 3.16-18'), const BibleRef(43, 3, 16, 18));
    expect(parseReference('jo 3 16'), const BibleRef(43, 3, 16, 16));
    expect(parseReference('Jó 1:1'), const BibleRef(18, 1, 1, 1));
    expect(parseReference('1 Jo 4:8'), const BibleRef(62, 4, 8, 8));
    expect(parseReference('1joão 4'), const BibleRef(62, 4, null, null));
    expect(parseReference('Sl 23'), const BibleRef(19, 23, null, null));
    expect(parseReference('  GÊNESIS   1 : 1 '), const BibleRef(1, 1, 1, 1));
    expect(parseReference('genesis 1'), const BibleRef(1, 1, null, null));
    expect(parseReference('Ct 2'), const BibleRef(22, 2, null, null));
    expect(parseReference('Ap. 22:21'), const BibleRef(66, 22, 21, 21));
  });

  test('rejeita o que não existe', () {
    expect(parseReference('Jo 22'), isNull);
    expect(parseReference('Jo 3:18-16'), isNull);
    expect(parseReference('amor de Deus'), isNull);
    expect(parseReference(''), isNull);
    expect(parseReference('Sl 0'), isNull);
    expect(parseReference('Jo 3:0'), isNull);
    expect(parseReference('4 Jo 1'), isNull);
  });

  test('format', () {
    expect(format(const BibleRef(43, 3, 16, 18)), 'João 3:16-18');
    expect(format(const BibleRef(43, 3, 16, 16)), 'João 3:16');
    expect(format(const BibleRef(19, 23, null, null)), 'Salmos 23');
  });
}
