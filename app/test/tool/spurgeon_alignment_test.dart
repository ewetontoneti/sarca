import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Cada leitura de Spurgeon em português tem a mesma referência do original
/// inglês (tool/sources/spurgeon/spurgeon_en.json). Assim uma edição manual
/// que troque dias ou manhã/noite não passa despercebida.
void main() {
  // Leituras trocadas por decisão do dono (Faith's Checkbook, 1888).
  const trocadas = {'05-29 noite', '11-05 manha'};

  test('Spurgeon: referências iguais às do original (366 × 2)', () {
    final pt =
        jsonDecode(File('assets/content/pt/spurgeon.json').readAsStringSync())
            as Map<String, dynamic>;
    final en =
        jsonDecode(
              File('tool/sources/spurgeon/spurgeon_en.json').readAsStringSync(),
            )
            as Map<String, dynamic>;
    expect(pt.keys.toSet(), en.keys.toSet());
    final wrong = <String>[];
    for (final day in pt.keys) {
      for (final (parte, part) in [
        ('manha', 'morning'),
        ('noite', 'evening'),
      ]) {
        final at = '$day $parte';
        final ref = (pt[day] as Map)[parte]['ref'];
        final refEn = (en[day] as Map)[part]['ref'];
        if (trocadas.contains(at)) {
          if (ref == refEn) wrong.add('$at deveria ser a leitura trocada');
        } else if (ref != refEn) {
          wrong.add('$at: $ref ≠ $refEn');
        }
      }
    }
    expect(wrong, isEmpty);
  });
}
