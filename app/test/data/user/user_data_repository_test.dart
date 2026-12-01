import 'package:drift/native.dart';
import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/bible/chapter_nav.dart';
import 'package:sarca/data/user/user_data_repository.dart';
import 'package:sarca/data/user/user_database.dart';

import '../../helpers/fixed_clock.dart';

void main() {
  late UserDatabase db;
  late UserDataRepository repo;
  late FixedClock clock;
  const jo316 = (book: 43, chapter: 3, verse: 16);
  const jo317 = (book: 43, chapter: 3, verse: 17);

  setUp(() {
    db = UserDatabase.forTesting(NativeDatabase.memory());
    clock = FixedClock(DateTime.utc(2026, 12, 1, 12));
    repo = UserDataRepository(db, clock);
  });
  tearDown(() => db.close());

  test('1 destaque ativo por versículo; trocar cor e remover', () async {
    await repo.setHighlight(jo316, 0);
    await repo.setHighlight(jo316, 3);
    await repo.setHighlight(jo317, 1);
    expect((await repo.watchChapterMarks(43, 3).first).colors, {16: 3, 17: 1});
    await repo.removeHighlight(jo316);
    expect((await repo.watchChapterMarks(43, 3).first).colors, {17: 1});
    final all = await db.select(db.highlights).get();
    expect(all, hasLength(2), reason: 'trocar a cor atualiza; nada é apagado');
    expect(all.where((h) => h.deletedAt == null), hasLength(1));
    await repo.setHighlight(jo316, 5);
    expect((await repo.watchChapterMarks(43, 3).first).colors[16], 5);
  });

  test('cor fora de 0..5 é recusada', () async {
    expect(() => repo.setHighlight(jo316, 6), throwsArgumentError);
  });

  test('nota vazia remove; longa é limitada a 2000', () async {
    await repo.saveNote(jo316, '  Deus amou  ');
    expect(await repo.noteFor(jo316), 'Deus amou');
    expect((await repo.watchChapterMarks(43, 3).first).notes, {16});
    await repo.saveNote(jo316, '   ');
    expect(await repo.noteFor(jo316), isNull);
    expect((await repo.watchChapterMarks(43, 3).first).notes, isEmpty);
    await repo.saveNote(jo316, 'a' * 2500);
    expect((await repo.noteFor(jo316))!.length, kMaxNoteLength);
  });

  test('favorito alterna', () async {
    await repo.toggleFavorite(jo316);
    expect((await repo.watchChapterMarks(43, 3).first).favorites, {16});
    await repo.toggleFavorite(jo316);
    expect((await repo.watchChapterMarks(43, 3).first).favorites, isEmpty);
    await repo.toggleFavorite(jo316);
    expect((await repo.watchChapterMarks(43, 3).first).favorites, {16});
  });

  test('capítulo lido: marcar, remarcar não duplica, desmarcar', () async {
    expect(await repo.setChapterRead(43, 3, true), isTrue);
    expect(await repo.setChapterRead(43, 3, true), isFalse);
    expect(await repo.watchReadChapterIndexes().first, {
      chapterIndex(const ChapterPos(43, 3)),
    });
    expect(await repo.watchReadChaptersOfBook(43).first, {3});
    expect(await repo.setChapterRead(43, 3, false), isTrue);
    expect(await repo.watchReadChapterIndexes().first, isEmpty);
    expect(await repo.setChapterRead(43, 3, true), isTrue);
    expect(await db.select(db.chapterReads).get(), hasLength(1));
  });

  test('ids são UUID v4 e datas vêm do relógio', () async {
    await repo.setHighlight(jo316, 2);
    final h = (await db.select(db.highlights).get()).single;
    expect(
      h.id,
      matches(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ),
      ),
    );
    expect(h.updatedAt, clock.value.millisecondsSinceEpoch);
    expect(h.app, 'biblia');
    clock.value = clock.value.add(const Duration(hours: 1));
    await repo.setHighlight(jo316, 4);
    final h2 = (await db.select(db.highlights).get()).single;
    expect(h2.updatedAt, clock.value.millisecondsSinceEpoch);
    expect(h2.createdAt, h.createdAt);
  });

  test('dia de atividade acumula tipos sem duplicar', () async {
    await repo.addActivity('2026-12-01', 'chapter');
    await repo.addActivity('2026-12-01', 'chapter');
    await repo.addActivity('2026-12-01', 'devotional');
    await repo.addActivity('2026-12-02', 'chapter');
    expect(await repo.watchActiveDays().first, {'2026-12-01', '2026-12-02'});
    final day = await (db.select(
      db.activityDays,
    )..where((d) => d.day.equals('2026-12-01'))).getSingle();
    expect(day.kinds.split(',').toSet(), {'chapter', 'devotional'});
  });

  test('conquista liberada uma vez só', () async {
    expect(await repo.unlockAchievement('firstChapter'), isTrue);
    clock.value = clock.value.add(const Duration(days: 1));
    expect(await repo.unlockAchievement('firstChapter'), isFalse);
    final a = await repo.watchAchievements().first;
    expect(a.keys, ['firstChapter']);
    expect(a['firstChapter'], DateTime.utc(2026, 12, 1, 12));
  });

  test(
    'watchMarks traz notas, ordena pelo mais recente e ignora removidos',
    () async {
      await repo.saveNote(jo316, 'primeira');
      clock.value = clock.value.add(const Duration(minutes: 1));
      await repo.saveNote(jo317, 'segunda');
      await repo.setHighlight(jo316, 1);
      final notes = await repo.watchMarks(MarkKind.note).first;
      expect(notes.map((m) => m.note), ['segunda', 'primeira']);
      expect(notes.first.ref, jo317);
      await repo.removeHighlight(jo316);
      expect(await repo.watchMarks(MarkKind.highlight).first, isEmpty);
    },
  );

  test('toques rápidos ao mesmo tempo não duplicam nem quebram', () async {
    await Future.wait([
      repo.setHighlight(jo316, 1),
      repo.setHighlight(jo316, 2),
      repo.toggleFavorite(jo316),
      repo.toggleFavorite(jo317),
      repo.saveNote(jo316, 'a'),
      repo.saveNote(jo316, 'b'),
      repo.setChapterRead(43, 3, true),
      repo.setChapterRead(43, 3, true),
      repo.addActivity('2026-12-01', 'chapter'),
      repo.addActivity('2026-12-01', 'devotional'),
    ]);
    expect(await db.select(db.highlights).get(), hasLength(1));
    expect(await db.select(db.favorites).get(), hasLength(2));
    expect(await db.select(db.notes).get(), hasLength(1));
    expect(await db.select(db.chapterReads).get(), hasLength(1));
    final day = (await db.select(db.activityDays).get()).single;
    expect(day.kinds.split(',').toSet(), {'chapter', 'devotional'});
    // Depois disso o versículo continua editável.
    await repo.removeHighlight(jo316);
    await repo.toggleFavorite(jo316);
    await repo.saveNote(jo316, '');
    final marks = await repo.watchChapterMarks(43, 3).first;
    expect(marks.colors, isEmpty);
    expect(marks.notes, isEmpty);
    expect(marks.favorites, {17});
  });

  test('anotação longa com emoji é cortada sem quebrar caractere', () async {
    final text = '${'a' * 1999}🙏🙏';
    await repo.saveNote(jo316, text);
    final body = (await repo.noteFor(jo316))!;
    expect(body.characters.length, kMaxNoteLength);
    expect(body.endsWith('🙏'), isTrue);
  });
}
