import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/data/user/user_data_repository.dart';
import 'package:sarca/data/user/user_database.dart';
import 'package:sarca/features/account/sync_codec.dart';

import '../../helpers/fixed_clock.dart';

void main() {
  late UserDatabase db;
  late UserDataRepository repo;

  setUp(() {
    db = UserDatabase.forTesting(NativeDatabase.memory());
    repo = UserDataRepository(db, FixedClock(DateTime.utc(2026, 12, 1, 12)));
  });
  tearDown(() => db.close());

  test(
    'codec: cada tipo vai e volta igual; a chave do destaque é "43:3:16"',
    () async {
      const v = (book: 43, chapter: 3, verse: 16);
      await repo.setHighlight(v, 2);
      await repo.saveNote(v, 'Deus amou');
      await repo.toggleFavorite(v);
      await repo.setChapterRead(43, 3, true);
      await repo.addActivity('2026-12-01', 'chapter');
      await repo.unlockAchievement('primeiro_capitulo');
      await repo.markDevotionalRead('12-01');
      final enrollment = await repo.startPlan('gospels30', '2026-12-01');
      await repo.setPlanDayDone(enrollment, 1, true);

      final expectedKeys = {
        'highlight': '43:3:16',
        'note': '43:3:16',
        'favorite': '43:3:16',
        'chapter_read': '43:3',
        'activity_day': '2026-12-01',
        'achievement': 'primeiro_capitulo',
        'devotional_read': '12-01',
        'plan_enrollment': enrollment,
        'plan_day': '$enrollment:1',
      };
      final kinds = syncKinds(db);
      expect(kinds.map((k) => k.kind).toSet(), expectedKeys.keys.toSet());
      for (final k in kinds) {
        final rows = await db.select(k.table).get();
        expect(rows, hasLength(1), reason: k.kind);
        final row = rows.single as dynamic;
        final record = k.encode(row.toJson() as Map<String, Object?>);
        expect(record.kind, k.kind);
        expect(record.key, expectedKeys[k.kind], reason: k.kind);
        // Volta igual: a linha refeita a partir da nuvem é a mesma.
        expect(k.decode(record.data), row, reason: k.kind);
      }
    },
  );

  test(
    'kSyncedKinds não tem diário/oração e o codec recusa tipo fora da lista',
    () {
      expect(kSyncedKinds, isNot(contains('prayer')));
      expect(kSyncedKinds.where((k) => k.contains('pray')), isEmpty);
      expect(syncKinds(db).every((k) => kSyncedKinds.contains(k.kind)), isTrue);
      expect(() => recordFor('prayer', 'x', const {}, 1), throwsArgumentError);
    },
  );
}
