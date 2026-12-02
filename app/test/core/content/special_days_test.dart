import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/content/special_days.dart';
import 'package:sarca/data/content/content_repository.dart';

Map<String, Object?> devo(String title) => {
  'title': title,
  'verse': {'ref': 'Jo 3:16', 'translation': 'blivre', 'text': 'x'},
  'body': ['y'],
  'application': 'z',
  'prayer': 'Amém.',
};

void main() {
  test('easterSunday: 2026-04-05, 2027-03-28, 2028-04-16, 2029-04-01, '
      '2030-04-21', () {
    expect(easterSunday(2026), DateTime(2026, 4, 5));
    expect(easterSunday(2027), DateTime(2027, 3, 28));
    expect(easterSunday(2028), DateTime(2028, 4, 16));
    expect(easterSunday(2029), DateTime(2029, 4, 1));
    expect(easterSunday(2030), DateTime(2030, 4, 21));
  });

  test('specialDayFor: 2027-03-26 sexta-santa, 2027-05-09 dia-das-maes, '
      '2027-08-08 dia-dos-pais, 2027-05-16 null', () {
    expect(specialDayFor(DateTime(2027, 3, 26, 23, 59)), 'sexta-santa');
    expect(specialDayFor(DateTime(2027, 3, 28)), 'pascoa');
    expect(specialDayFor(DateTime(2027, 5, 9)), 'dia-das-maes');
    expect(specialDayFor(DateTime(2027, 8, 8)), 'dia-dos-pais');
    expect(specialDayFor(DateTime(2027, 5, 16)), isNull);
    // 1º de maio de 2028 é segunda: o 2º domingo é o dia 14.
    expect(specialDayFor(DateTime(2028, 5, 14)), 'dia-das-maes');
    expect(specialDayFor(DateTime(2028, 5, 7)), isNull);
  });

  test('devotional("2027-03-28") devolve o especial pascoa; "2028-03-28" '
      'devolve o de 03-28', () async {
    final files = {
      'assets/content/pt/devocionais.json': jsonEncode({
        '03-28': devo('Do dia 28/03'),
      }),
      'assets/content/pt/devocionais_especiais.json': jsonEncode({
        'pascoa': devo('Ele ressuscitou'),
      }),
    };
    final repo = ContentRepository((key) async => files[key]!);
    expect((await repo.devotional('2027-03-28'))!.title, 'Ele ressuscitou');
    expect((await repo.devotional('2028-03-28'))!.title, 'Do dia 28/03');
    // Especial ainda sem texto: cai no do dia.
    final empty = ContentRepository(
      (key) async => key.endsWith('especiais.json') ? '{}' : files[key]!,
    );
    expect((await empty.devotional('2027-03-28'))!.title, 'Do dia 28/03');
  });
}
