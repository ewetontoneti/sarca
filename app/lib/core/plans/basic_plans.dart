import '../bible/chapter_nav.dart';

/// Os 4 planos básicos (grátis). O id gravado no banco é o [Enum.name].
enum BasicPlanId { bibleYear, newTestament90, psalmsProverbs31, gospels30 }

class ReadingPlan {
  const ReadingPlan(this.id, this.days);
  final BasicPlanId id;
  final int days;
}

const kBasicPlans = [
  ReadingPlan(BasicPlanId.bibleYear, 365),
  ReadingPlan(BasicPlanId.newTestament90, 90),
  ReadingPlan(BasicPlanId.psalmsProverbs31, 31),
  ReadingPlan(BasicPlanId.gospels30, 30),
];

ReadingPlan planById(BasicPlanId id) =>
    kBasicPlans.firstWhere((p) => p.id == id);

BasicPlanId? planIdFromName(String name) =>
    BasicPlanId.values.where((p) => p.name == name).firstOrNull;

/// Capítulos de cada dia do plano, em ordem.
List<List<ChapterPos>> planDays(BasicPlanId id) => _cache[id] ??= _build(id);

final _cache = <BasicPlanId, List<List<ChapterPos>>>{};

List<List<ChapterPos>> _build(BasicPlanId id) {
  final days = planById(id).days;
  switch (id) {
    case BasicPlanId.bibleYear:
      return _split(_range(1, 66), days);
    case BasicPlanId.newTestament90:
      return _split(_range(40, 66), days);
    case BasicPlanId.gospels30:
      return _split(_range(40, 43), days);
    case BasicPlanId.psalmsProverbs31:
      final psalms = _split(_range(19, 19), days);
      return [
        for (var d = 0; d < days; d++) [...psalms[d], ChapterPos(20, d + 1)],
      ];
  }
}

/// Todos os capítulos dos livros [first]..[last], em ordem canônica.
List<ChapterPos> _range(int first, int last) {
  final from = chapterIndex(ChapterPos(first, 1));
  final to = last == 66
      ? kTotalChapters
      : chapterIndex(ChapterPos(last + 1, 1));
  return [for (var i = from; i < to; i++) chapterAt(i)];
}

/// Divide em [days] grupos contíguos o mais iguais possível: o dia d
/// (base 0) recebe os itens [d*N ~/ D, (d+1)*N ~/ D).
List<List<ChapterPos>> _split(List<ChapterPos> all, int days) => [
  for (var d = 0; d < days; d++)
    all.sublist(d * all.length ~/ days, (d + 1) * all.length ~/ days),
];
