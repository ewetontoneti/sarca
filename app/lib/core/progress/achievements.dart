import '../bible/chapter_nav.dart';
import 'reading_progress.dart';
import 'streak.dart';

/// Conquistas simples (spec 8.2 "Progresso"). O código gravado é o `name`.
enum AchievementCode {
  firstChapter,
  streak7,
  streak30,
  gospels,
  psalms,
  newTestament,
  wholeBible,
}

/// Conquistas que o histórico atual já merece.
Set<AchievementCode> earnedAchievements({
  required Set<int> readChapterIndexes,
  required StreakInfo streak,
}) => {
  if (readChapterIndexes.isNotEmpty) AchievementCode.firstChapter,
  if (streak.best >= 7) AchievementCode.streak7,
  if (streak.best >= 30) AchievementCode.streak30,
  if (readAll(readChapterIndexes, [40, 41, 42, 43])) AchievementCode.gospels,
  if (readAll(readChapterIndexes, [19])) AchievementCode.psalms,
  if (readAll(readChapterIndexes, [for (var b = 40; b <= 66; b++) b]))
    AchievementCode.newTestament,
  if (readChapterIndexes.length >= kTotalChapters) AchievementCode.wholeBible,
};
