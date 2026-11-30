import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../tool/bible_import/db_writer.dart';
import '../../tool/bible_import/import_report.dart';
import '../../tool/bible_import/vpl_parser.dart';

void main() {
  final blivre = parseVpl(
    File('test/fixtures/mini_blivre_vpl.txt').readAsStringSync(),
    onSkipped: (_) {},
  );
  final nbv = parseVpl(
    File('test/fixtures/mini_nbv_vpl.txt').readAsStringSync(),
    onSkipped: (_) {},
  );

  late String path;
  setUp(() {
    path = '${Directory.systemTemp.createTempSync('sarca').path}/t.sqlite';
    writeBibleDb(path, {kBlivreInfo: blivre, kNbvInfo: nbv}, contentVersion: 7);
  });

  test('meta e traduções', () {
    final db = sqlite3.open(path);
    addTearDown(db.close);
    expect(
      db
          .select("SELECT value FROM meta WHERE key='content_version'")
          .single['value'],
      '7',
    );
    expect(
      db
          .select("SELECT value FROM meta WHERE key='schema_version'")
          .single['value'],
      '1',
    );
    final ts = db.select('SELECT id, sort FROM translations ORDER BY sort');
    expect(ts.map((r) => r['id']), ['blivre', 'nbv']);
  });

  test('versículos com verse_end', () {
    final db = sqlite3.open(path);
    addTearDown(db.close);
    final r = db.select(
      "SELECT verse_end FROM verses WHERE translation='blivre' AND book=41 AND chapter=5 AND verse=18",
    );
    expect(r.single['verse_end'], 19);
    expect(
      db
          .select("SELECT count(*) c FROM verses WHERE translation='nbv'")
          .single['c'],
      nbv.length,
    );
  });

  test('FTS ignora acento e caixa', () {
    final db = sqlite3.open(path);
    addTearDown(db.close);
    int count(String q) =>
        db.select(
              'SELECT count(*) c FROM verses_fts WHERE verses_fts MATCH ?',
              [q],
            ).single['c']
            as int;
    expect(count('"principio"'), greaterThan(0));
    expect(count('"PRINCÍPIO"'), greaterThan(0));
    expect(count('"decapolis"'), 1);
  });

  test('checkCompleteness aponta livros e capítulos faltando', () {
    final r = checkCompleteness(blivre);
    expect(r.missingBooks, contains('REV'));
    expect(r.missingBooks, isNot(contains('GEN')));
    expect(r.missingChapters, contains('GEN 2'));
    expect(r.verseCount, blivre.length);
    expect(r.isComplete, isFalse);
  });
}
