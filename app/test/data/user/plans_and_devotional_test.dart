import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/data/user/user_data_repository.dart';
import 'package:sarca/data/user/user_database.dart';

import '../../helpers/fixed_clock.dart';

void main() {
  late UserDatabase db;
  late UserDataRepository repo;
  late FixedClock clock;

  setUp(() {
    db = UserDatabase.forTesting(NativeDatabase.memory());
    clock = FixedClock(DateTime.utc(2026, 12, 1, 12));
    repo = UserDataRepository(db, clock);
  });
  tearDown(() => db.close());

  test('marcar devocional lido duas vezes deixa uma linha', () async {
    await Future.wait([
      repo.markDevotionalRead('2026-12-01'),
      repo.markDevotionalRead('2026-12-01'),
    ]);
    expect(await db.select(db.devotionalReads).get(), hasLength(1));
    expect(await repo.watchDevotionalRead('2026-12-01').first, isTrue);
    expect(await repo.watchDevotionalRead('2026-12-02').first, isFalse);
  });

  test(
    'startPlan duas vezes no mesmo plano devolve a mesma inscrição',
    () async {
      final a = await repo.startPlan('gospels30', '2026-12-01');
      final b = await repo.startPlan('gospels30', '2026-12-05');
      expect(b, a);
      final active = await repo.watchActiveEnrollments().first;
      expect(active.single, (
        id: a,
        planId: 'gospels30',
        startDay: '2026-12-01',
      ));
    },
  );

  test(
    'sair e começar de novo cria inscrição nova sem dias concluídos',
    () async {
      final a = await repo.startPlan('gospels30', '2026-12-01');
      await repo.setPlanDayDone(a, 1, true);
      await repo.leavePlan(a);
      expect(await repo.watchActiveEnrollments().first, isEmpty);
      clock.value = DateTime.utc(2026, 12, 3, 12);
      final b = await repo.startPlan('gospels30', '2026-12-03');
      expect(b, isNot(a));
      expect(await repo.watchPlanDaysDone(b).first, isEmpty);
      // A inscrição antiga não foi apagada de verdade.
      expect(await db.select(db.planEnrollments).get(), hasLength(2));
    },
  );

  test('ativas: a mais recente primeiro', () async {
    await repo.startPlan('bibleYear', '2026-12-01');
    clock.value = DateTime.utc(2026, 12, 2, 12);
    await repo.startPlan('psalmsProverbs31', '2026-12-02');
    final ids = (await repo.watchActiveEnrollments().first).map(
      (e) => e.planId,
    );
    expect(ids, ['psalmsProverbs31', 'bibleYear']);
  });

  test('setPlanDayDone idempotente; desmarcar grava deleted_at', () async {
    final a = await repo.startPlan('gospels30', '2026-12-01');
    await Future.wait([
      repo.setPlanDayDone(a, 1, true),
      repo.setPlanDayDone(a, 1, true),
      repo.setPlanDayDone(a, 2, true),
    ]);
    expect(await repo.watchPlanDaysDone(a).first, {1, 2});
    await repo.setPlanDayDone(a, 2, false);
    expect(await repo.watchPlanDaysDone(a).first, {1});
    final rows = await db.select(db.planDayCompletions).get();
    expect(rows, hasLength(2));
    expect(rows.where((r) => r.deletedAt != null), hasLength(1));
    await repo.setPlanDayDone(a, 2, true);
    expect(await repo.watchPlanDaysDone(a).first, {1, 2});
    expect(await db.select(db.planDayCompletions).get(), hasLength(2));
  });
}
