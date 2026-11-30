import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/bible/bible_ref.dart';
import 'package:sarca/core/bible/chapter_nav.dart';
import 'package:sarca/data/content/bible_repository.dart';
import 'package:sarca/data/content/content_database.dart';
import 'package:sarca/features/reader/parallel_view.dart';

/// Verificações sobre o banco real embutido no app (assets/db/biblia.sqlite).
void main() {
  late ContentDatabase db;
  late BibleRepository repo;

  setUpAll(() {
    final copy = File(
      '${Directory.systemTemp.createTempSync('sarca_real').path}/b.sqlite',
    );
    File('assets/db/biblia.sqlite').copySync(copy.path);
    db = ContentDatabase(NativeDatabase(copy));
    repo = BibleRepository(db);
  });
  tearDownAll(() => db.close());

  test('duas traduções completas', () async {
    expect((await repo.translations()).map((t) => t.id), ['blivre', 'nbv']);
    for (final t in ['blivre', 'nbv']) {
      for (var i = 0; i < kTotalChapters; i += 97) {
        expect(await repo.chapter(t, chapterAt(i)), isNotEmpty, reason: '$t $i');
      }
      expect(await repo.chapter(t, const ChapterPos(66, 22)), isNotEmpty);
    }
  });

  test('"jesus chorou" acha João 11:35 nas duas traduções', () async {
    for (final t in ['blivre', 'nbv']) {
      final r = await repo.search(t, 'jesus chorou');
      expect(
        r.hits.any((h) => h.book == 43 && h.chapter == 11 && h.verse == 35),
        isTrue,
        reason: t,
      );
    }
  });

  test('Sl 23 e Jo 3:16 existem', () async {
    final sl23 = parseReference('Sl 23')!;
    expect(await repo.verseExists('blivre', sl23), isTrue);
    expect(
      (await repo.chapter('blivre', ChapterPos(sl23.book, sl23.chapter))).length,
      6,
    );
    expect(await repo.verseExists('nbv', parseReference('Jo 3:16')!), isTrue);
  });

  test('busca sem acento, com símbolos e palavras comuns', () async {
    expect((await repo.search('blivre', 'fe')).total, greaterThan(100));
    expect((await repo.search('blivre', 'FÉ')).total, greaterThan(100));
    for (final q in ['"', '(', '-', 'NEAR(', 'a OR b', '*']) {
      await repo.search('blivre', q);
    }
    final many = await repo.search('blivre', 'senhor');
    expect(many.total, greaterThan(200));
    expect(many.hits.length, 200);
  });

  test('lado a lado alinha Marcos 5 (18-19 na Bíblia Livre)', () async {
    final pos = const ChapterPos(41, 5);
    final rows = alignVerses(
      await repo.chapter('blivre', pos),
      await repo.chapter('nbv', pos),
    );
    final r19 = rows.singleWhere((r) => r.verse == 19);
    expect(r19.left, isNull);
    expect(r19.right, isNotNull);
    expect(rows.singleWhere((r) => r.verse == 18).left!.verseEnd, 19);
  });
}
