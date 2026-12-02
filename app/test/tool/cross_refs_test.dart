import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../tool/bible_import/content_version.dart';
import '../../tool/bible_import/cross_refs.dart';
import '../../tool/bible_import/db_writer.dart';
import '../../tool/bible_import/vpl_parser.dart';

void main() {
  test('cross_refs: converte "Gen.1.1 John.1.1 334" e o intervalo '
      '"Ps.33.6-Ps.33.9"', () {
    final x = parseCrossRefs(
      'From Verse\tTo Verse\tVotes\t#cabeçalho\n'
      'Gen.1.1\tJohn.1.1\t334\n'
      'Gen.1.1\tPs.33.6-Ps.33.9\t61\n',
    );
    expect(x, hasLength(2));
    expect(
      [x[0].book, x[0].chapter, x[0].verse, x[0].toBook, x[0].toChapter],
      [1, 1, 1, 43, 1],
    );
    expect([x[0].toStart, x[0].toEnd, x[0].votes, x[0].rank], [1, 1, 334, 1]);
    expect(
      [x[1].toBook, x[1].toChapter, x[1].toStart, x[1].toEnd],
      [19, 33, 6, 9],
    );
    expect(x[1].rank, 2);
  });

  test('cross_refs: votos < 5 saem; no máximo 8 por versículo, mais votados '
      'primeiro', () {
    final lines = [
      for (var i = 1; i <= 10; i++) 'John.3.16\tRom.5.$i\t${i * 3}',
    ].join('\n');
    final x = parseCrossRefs(lines);
    // Votos 3 (i=1) sai; sobram 9 com >= 5; ficam os 8 mais votados.
    expect(x, hasLength(8));
    expect(x.map((r) => r.votes), [30, 27, 24, 21, 18, 15, 12, 9]);
    expect(x.map((r) => r.rank), [1, 2, 3, 4, 5, 6, 7, 8]);
  });

  test('cross_refs: alvo que não existe sai; intervalo entre capítulos fica '
      'só com o primeiro versículo', () {
    final x = parseCrossRefs(
      'Gen.1.1\tActs.28.29\t50\n'
      'Gen.1.1\tPs.33.20-Ps.34.2\t40\n'
      'Gen.1.1\tPs.33.6-Ps.33.30\t30\n',
      exists: (b, c, v) => !(b == 44 && c == 28 && v == 29) && v <= 22,
    );
    expect(x.map((r) => '${r.toBook}:${r.toChapter}:${r.toStart}-${r.toEnd}'), [
      '19:33:20-20',
      '19:33:6-22',
    ]);
  });

  test('db: grava a tabela cross_refs e o hash muda com ela', () {
    final verses = [const ParsedVerse(1, 1, 1, 1, 'No princípio')];
    final refs = parseCrossRefs('Gen.1.1\tJohn.1.1\t334');
    final path =
        '${Directory.systemTemp.createTempSync('sarca').path}/x.sqlite';
    writeBibleDb(
      path,
      {kBlivreInfo: verses},
      contentVersion: 1,
      crossRefs: refs,
    );
    final db = sqlite3.open(path);
    addTearDown(db.close);
    final row = db.select('SELECT * FROM cross_refs').single;
    expect(row['to_book'], 43);
    expect(row['rank'], 1);
    expect(
      contentHash({kBlivreInfo: verses}),
      isNot(contentHash({kBlivreInfo: verses}, crossRefs: refs)),
    );
  });
}
