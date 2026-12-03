// dart format width=80
// ignore_for_file: unused_local_variable, unused_import
import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:sarca/data/user/user_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'generated/schema.dart';

import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;
import 'generated/schema_v3.dart' as v3;
import 'generated/schema_v4.dart' as v4;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('simple database migrations', () {
    // These simple tests verify all possible schema updates with a simple (no
    // data) migration. This is a quick way to ensure that written database
    // migrations properly alter the schema.
    const versions = GeneratedHelper.versions;
    for (final (i, fromVersion) in versions.indexed) {
      group('from $fromVersion', () {
        for (final toVersion in versions.skip(i + 1)) {
          test('to $toVersion', () async {
            final schema = await verifier.schemaAt(fromVersion);
            final db = UserDatabase(schema.newConnection());
            await verifier.migrateAndValidate(db, toVersion);
            await db.close();
          });
        }
      });
    }
  });

  // Dados de quem já usa o app (v1) chegam intactos na v2; duplicatas de
  // um mesmo versículo/capítulo viram uma só linha, a mais recente.
  test('v1 → v2 mantém os dados e une duplicatas na mais recente', () async {
    const app = 'biblia';
    final oldHighlights = [
      const v1.HighlightsData(
        id: 'h1',
        book: 43,
        chapter: 3,
        verse: 16,
        color: 0,
        createdAt: 1,
        updatedAt: 1,
        app: app,
      ),
      const v1.HighlightsData(
        id: 'h2',
        book: 43,
        chapter: 3,
        verse: 16,
        color: 2,
        createdAt: 2,
        updatedAt: 5,
        app: app,
      ),
      const v1.HighlightsData(
        id: 'h3',
        book: 1,
        chapter: 1,
        verse: 1,
        color: 1,
        createdAt: 3,
        updatedAt: 3,
        deletedAt: 4,
        app: app,
      ),
    ];
    final expectedHighlights = [
      const v2.HighlightsData(
        id: 'h2',
        book: 43,
        chapter: 3,
        verse: 16,
        color: 2,
        createdAt: 2,
        updatedAt: 5,
        app: app,
      ),
      const v2.HighlightsData(
        id: 'h3',
        book: 1,
        chapter: 1,
        verse: 1,
        color: 1,
        createdAt: 3,
        updatedAt: 3,
        deletedAt: 4,
        app: app,
      ),
    ];
    final oldNotes = [
      const v1.NotesData(
        id: 'n1',
        book: 19,
        chapter: 23,
        verse: 1,
        body: 'O Senhor é o meu pastor',
        createdAt: 1,
        updatedAt: 2,
        app: app,
      ),
    ];
    final expectedNotes = [
      const v2.NotesData(
        id: 'n1',
        book: 19,
        chapter: 23,
        verse: 1,
        body: 'O Senhor é o meu pastor',
        createdAt: 1,
        updatedAt: 2,
        app: app,
      ),
    ];
    final oldFavorites = [
      const v1.FavoritesData(
        id: 'f1',
        book: 45,
        chapter: 8,
        verse: 28,
        createdAt: 1,
        updatedAt: 9,
        app: app,
      ),
      const v1.FavoritesData(
        id: 'f2',
        book: 45,
        chapter: 8,
        verse: 28,
        createdAt: 2,
        updatedAt: 3,
        deletedAt: 3,
        app: app,
      ),
    ];
    final expectedFavorites = [
      const v2.FavoritesData(
        id: 'f1',
        book: 45,
        chapter: 8,
        verse: 28,
        createdAt: 1,
        updatedAt: 9,
        app: app,
      ),
    ];
    final oldReads = [
      const v1.ChapterReadsData(
        id: 'c1',
        book: 43,
        chapter: 1,
        createdAt: 1,
        updatedAt: 1,
        app: app,
      ),
      const v1.ChapterReadsData(
        id: 'c2',
        book: 31,
        chapter: 1,
        createdAt: 2,
        updatedAt: 2,
        app: app,
      ),
    ];
    final expectedReads = [
      const v2.ChapterReadsData(
        id: 'c1',
        book: 43,
        chapter: 1,
        createdAt: 1,
        updatedAt: 1,
        app: app,
      ),
      const v2.ChapterReadsData(
        id: 'c2',
        book: 31,
        chapter: 1,
        createdAt: 2,
        updatedAt: 2,
        app: app,
      ),
    ];
    final oldDays = [
      const v1.ActivityDaysData(
        day: '2026-12-01',
        kinds: 'chapter',
        updatedAt: 1,
      ),
    ];
    final expectedDays = [
      const v2.ActivityDaysData(
        day: '2026-12-01',
        kinds: 'chapter',
        updatedAt: 1,
        app: app,
      ),
    ];
    final oldAchievements = [
      const v1.AchievementsData(code: 'firstChapter', unlockedAt: 1),
    ];
    final expectedAchievements = [
      const v2.AchievementsData(code: 'firstChapter', unlockedAt: 1, app: app),
    ];

    await verifier.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 2,
      createOld: v1.DatabaseAtV1.new,
      createNew: v2.DatabaseAtV2.new,
      openTestedDatabase: UserDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.highlights, oldHighlights);
        batch.insertAll(oldDb.notes, oldNotes);
        batch.insertAll(oldDb.favorites, oldFavorites);
        batch.insertAll(oldDb.chapterReads, oldReads);
        batch.insertAll(oldDb.activityDays, oldDays);
        batch.insertAll(oldDb.achievements, oldAchievements);
      },
      validateItems: (newDb) async {
        Future<List<T>> all<T>(TableInfo<Table, T> t, String key) =>
            (newDb.select(
              t,
            )..orderBy([(_) => OrderingTerm.asc(CustomExpression(key))])).get();
        expect(await all(newDb.highlights, 'id'), expectedHighlights);
        expect(await all(newDb.notes, 'id'), expectedNotes);
        expect(await all(newDb.favorites, 'id'), expectedFavorites);
        expect(await all(newDb.chapterReads, 'id'), expectedReads);
        expect(await all(newDb.activityDays, 'day'), expectedDays);
        expect(await all(newDb.achievements, 'code'), expectedAchievements);
      },
    );
  });

  test('v2 → v3 mantém todos os dados e cria as tabelas de planos', () async {
    const app = 'biblia';
    final hl = [
      const v2.HighlightsData(
        id: 'h1',
        book: 43,
        chapter: 3,
        verse: 16,
        color: 2,
        createdAt: 1,
        updatedAt: 5,
        app: app,
      ),
    ];
    final notes = [
      const v2.NotesData(
        id: 'n1',
        book: 19,
        chapter: 23,
        verse: 1,
        body: 'Meu pastor',
        createdAt: 1,
        updatedAt: 2,
        app: app,
      ),
    ];
    final favs = [
      const v2.FavoritesData(
        id: 'f1',
        book: 45,
        chapter: 8,
        verse: 28,
        createdAt: 1,
        updatedAt: 9,
        deletedAt: 9,
        app: app,
      ),
    ];
    final reads = [
      const v2.ChapterReadsData(
        id: 'c1',
        book: 43,
        chapter: 1,
        createdAt: 1,
        updatedAt: 1,
        app: app,
      ),
    ];
    final days = [
      const v2.ActivityDaysData(
        day: '2026-12-01',
        kinds: 'chapter',
        updatedAt: 1,
        app: app,
      ),
    ];
    final ach = [
      const v2.AchievementsData(code: 'firstChapter', unlockedAt: 1, app: app),
    ];

    await verifier.testWithDataIntegrity(
      oldVersion: 2,
      newVersion: 3,
      createOld: v2.DatabaseAtV2.new,
      createNew: v3.DatabaseAtV3.new,
      openTestedDatabase: UserDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.highlights, hl);
        batch.insertAll(oldDb.notes, notes);
        batch.insertAll(oldDb.favorites, favs);
        batch.insertAll(oldDb.chapterReads, reads);
        batch.insertAll(oldDb.activityDays, days);
        batch.insertAll(oldDb.achievements, ach);
      },
      validateItems: (newDb) async {
        expect(
          (await newDb.select(newDb.highlights).get()).single.toJson(),
          hl.single.toJson(),
        );
        expect(
          (await newDb.select(newDb.notes).get()).single.toJson(),
          notes.single.toJson(),
        );
        expect(
          (await newDb.select(newDb.favorites).get()).single.toJson(),
          favs.single.toJson(),
        );
        expect(
          (await newDb.select(newDb.chapterReads).get()).single.toJson(),
          reads.single.toJson(),
        );
        expect(
          (await newDb.select(newDb.activityDays).get()).single.toJson(),
          days.single.toJson(),
        );
        expect(
          (await newDb.select(newDb.achievements).get()).single.toJson(),
          ach.single.toJson(),
        );
        expect(await newDb.select(newDb.devotionalReads).get(), isEmpty);
        expect(await newDb.select(newDb.planEnrollments).get(), isEmpty);
        expect(await newDb.select(newDb.planDayCompletions).get(), isEmpty);
      },
    );
  });

  test('v3 → v4 mantém os planos e cria o diário de oração vazio', () async {
    const app = 'biblia';
    final hl = [
      const v3.HighlightsData(
        id: 'h1',
        book: 43,
        chapter: 3,
        verse: 16,
        color: 2,
        createdAt: 1,
        updatedAt: 5,
        app: app,
      ),
    ];
    final dev = [
      const v3.DevotionalReadsData(
        id: 'd1',
        dayKey: '2026-12-01',
        createdAt: 1,
        updatedAt: 1,
        app: app,
      ),
    ];
    final enr = [
      const v3.PlanEnrollmentsData(
        id: 'e1',
        planId: 'tema:ansiedade',
        startDay: '2026-12-01',
        createdAt: 1,
        updatedAt: 1,
        app: app,
      ),
    ];
    final done = [
      const v3.PlanDayCompletionsData(
        id: 'p1',
        enrollmentId: 'e1',
        day: 1,
        createdAt: 1,
        updatedAt: 1,
        app: app,
      ),
    ];

    await verifier.testWithDataIntegrity(
      oldVersion: 3,
      newVersion: 4,
      createOld: v3.DatabaseAtV3.new,
      createNew: v4.DatabaseAtV4.new,
      openTestedDatabase: UserDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.highlights, hl);
        batch.insertAll(oldDb.devotionalReads, dev);
        batch.insertAll(oldDb.planEnrollments, enr);
        batch.insertAll(oldDb.planDayCompletions, done);
      },
      validateItems: (newDb) async {
        expect(
          (await newDb.select(newDb.highlights).get()).single.toJson(),
          hl.single.toJson(),
        );
        expect(
          (await newDb.select(newDb.devotionalReads).get()).single.toJson(),
          dev.single.toJson(),
        );
        expect(
          (await newDb.select(newDb.planEnrollments).get()).single.toJson(),
          enr.single.toJson(),
        );
        expect(
          (await newDb.select(newDb.planDayCompletions).get()).single.toJson(),
          done.single.toJson(),
        );
        expect(await newDb.select(newDb.prayerRequests).get(), isEmpty);
      },
    );
  });
}
