import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/bible/bible_ref.dart';
import 'package:sarca/core/content/content_day.dart';

import '../../tool/validate_content.dart';

/// O conteúdo embutido no app passa no validador contra a Bíblia real.
void main() {
  test('conteúdo real sem erros', () {
    final errors = validateRealContent();
    expect(errors.map((e) => e.toString()).toList(), isEmpty);
  });

  test('366 versículos do dia, sem repetir referência no ano', () {
    final v =
        (jsonDecode(
                  File(
                    'assets/content/pt/versiculos_do_dia.json',
                  ).readAsStringSync(),
                )
                as Map)
            .cast<String, String>();
    expect(v.keys.toSet(), allContentDayKeys().toSet());
    final refs = [
      for (final k in allContentDayKeys()) format(parseReference(v[k]!)!),
    ];
    expect(refs.toSet(), hasLength(366), reason: 'referência repetida');
  });

  test('devocionais de 02/12 a 31/12, 01/01 e 29/02', () {
    final d =
        (jsonDecode(
                  File('assets/content/pt/devocionais.json').readAsStringSync(),
                )
                as Map)
            .cast<String, Object?>();
    final need = [
      for (var day = 2; day <= 31; day++)
        '12-${day.toString().padLeft(2, '0')}',
      '01-01',
      '02-29',
    ];
    expect(need.where((k) => !d.containsKey(k)).toList(), isEmpty);
  });
}
