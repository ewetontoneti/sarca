import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/bible_import/vpl_parser.dart';

List<ParsedVerse> _parse(String fixture, [List<String>? skipped]) => parseVpl(
  File('test/fixtures/$fixture').readAsStringSync(),
  onSkipped: (skipped ?? <String>[]).add,
);

ParsedVerse _find(List<ParsedVerse> vs, int book, int chapter, int verse) =>
    vs.singleWhere(
      (v) => v.book == book && v.chapter == chapter && v.verse == verse,
    );

void main() {
  test('códigos VPL do ebible cobrem os 66 livros em ordem', () {
    expect(kVplCodes.length, 66);
    expect(kVplCodes.first, 'GEN');
    expect(kVplCodes[42], 'JOH');
    expect(kVplCodes.last, 'REV');
  });

  test('lê livro, capítulo e versículo; ignora apócrifos', () {
    final skipped = <String>[];
    final vs = _parse('mini_blivre_vpl.txt', skipped);
    expect(vs.first.book, 1);
    expect(vs.first.chapter, 1);
    expect(vs.first.verse, 1);
    expect(vs.first.verseEnd, 1);
    expect(vs.first.text, 'No princípio criou Deus os céus e a terra.');
    expect(_find(vs, 43, 3, 16).text, startsWith('Porque Deus amou'));
    expect(skipped, contains(startsWith('TOB')));
  });

  test('versículo vazio é pulado e não vira combinado', () {
    final skipped = <String>[];
    final vs = _parse('mini_blivre_vpl.txt', skipped);
    expect(vs.where((v) => v.book == 44 && v.verse == 29), isEmpty);
    expect(_find(vs, 44, 28, 28).verseEnd, 28);
    expect(skipped, contains(startsWith('ACT 28:29')));
  });

  test('lacuna na numeração vira versículo combinado', () {
    final vs = _parse('mini_blivre_vpl.txt');
    expect(_find(vs, 41, 5, 18).verseEnd, 19);
    expect(_find(vs, 41, 5, 20).verseEnd, 20);
  });

  test('limpeza tipográfica', () {
    final b = _parse('mini_blivre_vpl.txt');
    expect(
      _find(b, 41, 14, 70).text,
      'pois também és galileu, e tua fala é semelhante”.',
    );
    expect(_find(b, 23, 14, 23).text, endsWith('poças d’água.'));
    expect(_find(b, 41, 5, 18).text, contains('e [como] teve'));
    expect(_find(b, 44, 28, 28).text, 'e eles [a] ouvirão.');

    final n = _parse('mini_nbv_vpl.txt');
    expect(
      _find(n, 4, 14, 7).text,
      'passaram por En-Mispate — mais tarde chamada de Cades.',
    );
    expect(_find(n, 1, 12, 19).text, endsWith('minha irmã”.'));
    expect(_find(n, 2, 32, 24).text, 'e — veja só! — surgiu esse bezerro!”');
  });

  test('espaço que falta depois da pontuação é posto', () {
    expect(
      cleanVerseText('escarneçam de mim.Porém seu escudeiro'),
      'escarneçam de mim. Porém seu escudeiro',
    );
    expect(
      cleanVerseText('E os levitas foram:Jesua, Binui'),
      'E os levitas foram: Jesua, Binui',
    );
    expect(cleanVerseText('o SENHOR?Nem'), 'o SENHOR? Nem');
    expect(cleanVerseText('Sobre Moabe.Assim diz'), 'Sobre Moabe. Assim diz');
    expect(cleanVerseText('Maer-Salal-Has-Baz.'), 'Maer-Salal-Has-Baz.');
  });

  test('nenhum texto com marcação ou espaço sobrando', () {
    for (final f in ['mini_blivre_vpl.txt', 'mini_nbv_vpl.txt']) {
      for (final v in _parse(f)) {
        expect(v.text, v.text.trim());
        expect(v.text.contains('  '), isFalse);
        expect(
          RegExp(r'[\\{}<>    ´]').hasMatch(v.text),
          isFalse,
          reason: v.text,
        );
      }
    }
  });

  test('correção específica é aplicada e falha alto se não achar', () {
    final vs = _parse('mini_blivre_vpl.txt');
    const fix = TextCorrection(38, 7, 13, 'tamb em', 'também');
    final fixed = applyCorrections(vs, [fix]);
    expect(_find(fixed, 38, 7, 13).text, contains('assim também quando'));
    expect(
      () => applyCorrections(vs, [const TextCorrection(1, 1, 1, 'xyz', 'w')]),
      throwsStateError,
    );
  });
}
