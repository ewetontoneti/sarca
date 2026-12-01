import '../../core/progress/achievements.dart';
import '../../l10n/app_localizations.dart';

/// Nome de cada conquista no idioma do app.
String achievementTitle(AppLocalizations l, AchievementCode c) => switch (c) {
  AchievementCode.firstChapter => l.achFirstChapter,
  AchievementCode.streak7 => l.achStreak7,
  AchievementCode.streak30 => l.achStreak30,
  AchievementCode.gospels => l.achGospels,
  AchievementCode.psalms => l.achPsalms,
  AchievementCode.newTestament => l.achNewTestament,
  AchievementCode.wholeBible => l.achWholeBible,
};
