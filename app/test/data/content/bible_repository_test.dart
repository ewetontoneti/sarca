import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/bible/bible_ref.dart';
import 'package:sarca/core/bible/chapter_nav.dart';
import 'package:sarca/data/content/bible_repository.dart';
import 'package:sarca/data/content/content_database.dart';

import '../../../tool/bible_import/db_writer.dart';
import '../../../tool/bible_import/vpl_parser.dart';

void main() {
  late ContentDatabase db;
  late BibleRepository repo;

  setUpAll(() {
    List<ParsedVerse> read(String f) => parseVpl(
      File('test/fixtures/$f').readAsStringSync(),
      onSkipped: (_) {},
    );
    final path =
        '${Directory.systemTemp.createTempSync('sarca_repo').path}/b.sqlite';
    writeBibleDb(path, {
      kBlivreInfo: read('mini_blivre_vpl.txt'),
      kNbvInfo: read('mini_nbv_vpl.txt'),
    }, contentVersion: 1);
    db = ContentDatabase(NativeDatabase(File(path)));
    repo = BibleRepository(db);
  });
  tearDownAll(() => db.close());

  test('traduções em ordem', () async {
    final ts = await repo.translations();
    expect(ts.map((t) => t.id), ['blivre', 'nbv']);
    expect(ts.first.shortName, 'BLIVRE');
    expect(ts.last.license, contains('CC BY-SA 4.0'));
  });

  test('chapter devolve em ordem, inclusive combinado', () async {
    final vs = await repo.chapter('blivre', const ChapterPos(41, 5));
    expect(vs.map((v) => v.verse), [18, 20]);
    expect(vs.first.verseEnd, 19);
    final gen = await repo.chapter('blivre', const ChapterPos(1, 1));
    expect(gen.map((v) => v.verse), [1, 2, 3]);
    expect(gen.first.text, startsWith('No princípio'));
  });

  test('capítulo inexistente devolve lista vazia', () async {
    expect(await repo.chapter('blivre', const ChapterPos(66, 22)), isEmpty);
  });

  test('busca ignora acento e caixa', () async {
    expect((await repo.search('blivre', 'PRINCIPIO')).total, 1);
    expect((await repo.search('blivre', 'princípio')).total, 1);
    expect((await repo.search('nbv', 'princípio')).total, 1);
    final r = await repo.search('blivre', 'deus amou');
    expect(r.hits.single.book, 43);
    expect(r.hits.single.snippet, contains('\u0002Deus\u0003'));
  });

  test('busca não quebra com símbolos e operadores', () async {
    for (final q in ['"', 'luz*', '-', '(', 'AND', 'NEAR(', 'a OR', '^', ':']) {
      await repo.search('blivre', q);
    }
    expect((await repo.search('blivre', '   ')).total, 0);
    expect((await repo.search('blivre', '"(')).total, 0);
  });

  test('busca ordenada e com limite', () async {
    final r = await repo.search('blivre', 'e', limit: 2);
    expect(r.total, greaterThan(2));
    expect(r.hits.length, 2);
    expect(r.hits.first.book, lessThanOrEqualTo(r.hits.last.book));
  });

  test('verseExists considera versículo combinado', () async {
    expect(
      await repo.verseExists('blivre', const BibleRef(1, 1, 1, 1)),
      isTrue,
    );
    expect(
      await repo.verseExists('blivre', const BibleRef(1, 1, 999, 999)),
      isFalse,
    );
    expect(
      await repo.verseExists('blivre', const BibleRef(41, 5, 19, 19)),
      isTrue,
    );
    expect(
      await repo.verseExists('blivre', const BibleRef(1, 1, 2, 3)),
      isTrue,
    );
    expect(
      await repo.verseExists('blivre', const BibleRef(1, 1, 2, 4)),
      isFalse,
    );
    expect(
      await repo.verseExists('blivre', const BibleRef(1, 1, null, null)),
      isTrue,
    );
  });
}
