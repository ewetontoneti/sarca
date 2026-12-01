import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/bible/chapter_nav.dart';
import 'package:sarca/core/plans/basic_plans.dart';
import 'package:sarca/core/plans/plan_progress.dart';

List<int> flat(BasicPlanId id) => [
  for (final day in planDays(id))
    for (final p in day) chapterIndex(p),
];

void main() {
  test('cada plano cobre exatamente sua faixa, sem repetir nem pular', () {
    final gen = chapterIndex(const ChapterPos(1, 1));
    final mat = chapterIndex(const ChapterPos(40, 1));
    final ap22 = chapterIndex(const ChapterPos(66, 22));
    final jo21 = chapterIndex(const ChapterPos(43, 21));
    expect(flat(BasicPlanId.bibleYear), [for (var i = gen; i <= ap22; i++) i]);
    expect(flat(BasicPlanId.newTestament90), [
      for (var i = mat; i <= ap22; i++) i,
    ]);
    expect(flat(BasicPlanId.gospels30), [for (var i = mat; i <= jo21; i++) i]);
    final sp = flat(BasicPlanId.psalmsProverbs31).toSet();
    expect(sp, hasLength(150 + 31));
  });

  test('número de dias de cada plano', () {
    for (final p in kBasicPlans) {
      expect(planDays(p.id), hasLength(p.days), reason: p.id.name);
    }
    expect([for (final p in kBasicPlans) p.days], [365, 90, 31, 30]);
  });

  test('Bíblia em 1 ano: cada dia com 3 ou 4 capítulos', () {
    for (final d in planDays(BasicPlanId.bibleYear)) {
      expect(d.length, inInclusiveRange(3, 4));
    }
  });

  test('Salmos e Provérbios: dia 1 e dia 31', () {
    final days = planDays(BasicPlanId.psalmsProverbs31);
    expect(days.first, [
      for (var c = 1; c <= 4; c++) ChapterPos(19, c),
      const ChapterPos(20, 1),
    ]);
    expect(days.last.last, const ChapterPos(20, 31));
    expect(
      days.last.where((p) => p.book == 19).last,
      const ChapterPos(19, 150),
    );
  });

  test('calendarDay conta por data local, inclusive na virada do ano', () {
    expect(calendarDay('2026-12-30', '2026-12-30'), 1);
    expect(calendarDay('2026-12-30', '2027-01-02'), 4);
    expect(calendarDay('2027-02-27', '2027-03-01'), 3);
    expect(calendarDay('2028-02-28', '2028-03-01'), 3);
  });

  test('nextDayToRead pula concluídos e devolve null no fim', () {
    expect(nextDayToRead({}, 30), 1);
    expect(nextDayToRead({1, 2, 4}, 30), 3);
    expect(nextDayToRead({for (var d = 1; d <= 30; d++) d}, 30), isNull);
  });
}
