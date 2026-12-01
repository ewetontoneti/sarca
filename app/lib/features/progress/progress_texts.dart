import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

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

/// Como conseguir cada conquista.
String achievementDescription(AppLocalizations l, AchievementCode c) =>
    switch (c) {
      AchievementCode.firstChapter => l.achFirstChapterDesc,
      AchievementCode.streak7 => l.achStreak7Desc,
      AchievementCode.streak30 => l.achStreak30Desc,
      AchievementCode.gospels => l.achGospelsDesc,
      AchievementCode.psalms => l.achPsalmsDesc,
      AchievementCode.newTestament => l.achNewTestamentDesc,
      AchievementCode.wholeBible => l.achWholeBibleDesc,
    };

/// "12,3% da Bíblia" (fração 0..1, uma casa decimal no formato do idioma).
String percentReadLabel(BuildContext context, double fraction) {
  final l = AppLocalizations.of(context);
  final locale = Localizations.localeOf(context).toString();
  return l.percentRead(NumberFormat('0.0', locale).format(fraction * 100));
}
