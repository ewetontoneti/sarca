import '../../core/bible/books.dart';
import '../../core/bible/chapter_nav.dart';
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

/// "Salmos 1–4, Provérbios 1": capítulos seguidos do mesmo livro juntos.
String passagesLabel(List<ChapterPos> chapters) {
  final parts = <String>[];
  var i = 0;
  while (i < chapters.length) {
    final first = chapters[i];
    var last = first;
    while (i + 1 < chapters.length &&
        chapters[i + 1].book == first.book &&
        chapters[i + 1].chapter == last.chapter + 1) {
      last = chapters[++i];
    }
    final name = bookByNumber(first.book).name;
    parts.add(
      first == last
          ? '$name ${first.chapter}'
          : '$name ${first.chapter}–${last.chapter}',
    );
    i++;
  }
  return parts.join(', ');
}
