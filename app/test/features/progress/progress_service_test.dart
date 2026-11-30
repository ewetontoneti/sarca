import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/bible/chapter_nav.dart';
import 'package:sarca/core/progress/achievements.dart';
import 'package:sarca/data/user/user_data_repository.dart';
import 'package:sarca/data/user/user_database.dart';
import 'package:sarca/features/progress/progress_service.dart';

import '../../helpers/fixed_clock.dart';

void main() {
  late UserDatabase db;
  late UserDataRepository repo;
  late FixedClock clock;
  late ProgressService service;

  setUp(() {
    db = UserDatabase.forTesting(NativeDatabase.memory());
    clock = FixedClock(DateTime(2026, 12, 1, 23, 59)); // hora local
    repo = UserDataRepository(db, clock);
    service = ProgressService(repo, clock);
  });
  tearDown(() => db.close());

  test('23:59 conta para aquele dia; 00:01 para o seguinte', () async {
    await service.completeChapter(const ChapterPos(43, 1));
    expect(await repo.watchActiveDays().first, {'2026-12-01'});
    clock.value = DateTime(2026, 12, 2, 0, 1);
    await service.completeChapter(const ChapterPos(43, 2));
    expect(await repo.watchActiveDays().first, {'2026-12-01', '2026-12-02'});
  });

  test('primeiro capítulo libera firstChapter uma vez só', () async {
    expect(await service.completeChapter(const ChapterPos(1, 1)), {
      AchievementCode.firstChapter,
    });
    expect(await service.completeChapter(const ChapterPos(1, 2)), isEmpty);
    expect((await repo.watchAchievements().first).keys, ['firstChapter']);
  });

  test('desmarcar não apaga o dia nem a conquista', () async {
    await service.completeChapter(const ChapterPos(1, 1));
    await service.uncompleteChapter(const ChapterPos(1, 1));
    expect(await repo.watchReadChapterIndexes().first, isEmpty);
    expect(await repo.watchActiveDays().first, {'2026-12-01'});
    expect((await repo.watchAchievements().first).keys, ['firstChapter']);
  });

  test(
    'concluir de novo o mesmo capítulo no mesmo dia não duplica nada',
    () async {
      await service.completeChapter(const ChapterPos(1, 1));
      expect(await service.completeChapter(const ChapterPos(1, 1)), isEmpty);
      expect(await repo.watchReadChapterIndexes().first, {0});
    },
  );

  test('7 dias seguidos liberam streak7', () async {
    Set<AchievementCode> last = {};
    for (var d = 0; d < 7; d++) {
      clock.value = DateTime(2026, 12, 1 + d, 9);
      last = await service.completeChapter(ChapterPos(40, 1 + d));
    }
    expect(last, contains(AchievementCode.streak7));
  });

  test('atividade de outro tipo (devocional) também conta o dia', () async {
    await service.recordActivity('devotional');
    expect(await repo.watchActiveDays().first, {'2026-12-01'});
  });
}
