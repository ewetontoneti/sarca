import '../../core/plans/basic_plans.dart';
import '../../l10n/app_localizations.dart';

String planTitle(AppLocalizations l, BasicPlanId id) => switch (id) {
  BasicPlanId.bibleYear => l.planBibleYear,
  BasicPlanId.newTestament90 => l.planNewTestament90,
  BasicPlanId.psalmsProverbs31 => l.planPsalmsProverbs31,
  BasicPlanId.gospels30 => l.planGospels30,
};

String planDescription(AppLocalizations l, BasicPlanId id) => switch (id) {
  BasicPlanId.bibleYear => l.planBibleYearDesc,
  BasicPlanId.newTestament90 => l.planNewTestament90Desc,
  BasicPlanId.psalmsProverbs31 => l.planPsalmsProverbs31Desc,
  BasicPlanId.gospels30 => l.planGospels30Desc,
};
