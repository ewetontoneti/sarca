import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/plans/basic_plans.dart';
import 'package:sarca/core/progress/achievements.dart';
import 'package:sarca/data/user/user_data_repository.dart';
import 'package:sarca/data/user/user_database.dart';
import 'package:sarca/features/plans/plan_service.dart';
import 'package:sarca/features/progress/progress_service.dart';

import '../../helpers/fixed_clock.dart';

void main() {
  test(
    'completeDay marca capítulos, grava o dia e conta a sequência',
    () async {
      final db = UserDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final clock = FixedClock(DateTime(2026, 12, 1, 10));
      final repo = UserDataRepository(db, clock);
      final service = PlanService(repo, ProgressService(repo, clock));
      final e = await repo.startPlan('psalmsProverbs31', '2026-12-01');

      final unlocked = await service.completeDay(
        e,
        BasicPlanId.psalmsProverbs31,
        1,
      );
      expect(unlocked, {AchievementCode.firstChapter});
      expect(await repo.watchPlanDaysDone(e).first, {1});
      expect((await repo.watchReadChapterIndexes().first), hasLength(5));
      final day = (await db.select(db.activityDays).get()).single;
      expect(day.day, '2026-12-01');
      expect(day.kinds, contains('plan'));

      // Repetir não duplica nada.
      expect(
        await service.completeDay(e, BasicPlanId.psalmsProverbs31, 1),
        isEmpty,
      );
      expect(await db.select(db.planDayCompletions).get(), hasLength(1));
      expect(await db.select(db.chapterReads).get(), hasLength(5));

      // Desfazer o dia não desmarca capítulos (nunca se perde leitura).
      await service.uncompleteDay(e, 1);
      expect(await repo.watchPlanDaysDone(e).first, isEmpty);
      expect((await repo.watchReadChapterIndexes().first), hasLength(5));
    },
  );

  test('isFinished: falso no meio, verdadeiro com todos os dias', () async {
    final db = UserDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final clock = FixedClock(DateTime(2026, 12, 1, 10));
    final repo = UserDataRepository(db, clock);
    final service = PlanService(repo, ProgressService(repo, clock));
    final e = await repo.startPlan('psalmsProverbs31', '2026-12-01');
    const plan = BasicPlanId.psalmsProverbs31;
    for (var d = 1; d <= 30; d++) {
      await repo.setPlanDayDone(e, d, true);
    }
    expect(await service.isFinished(e, plan), isFalse);
    await service.completeDay(e, plan, 31);
    expect(await service.isFinished(e, plan), isTrue);
  });
}
