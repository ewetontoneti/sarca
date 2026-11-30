import '../../core/bible/chapter_nav.dart';
import '../../core/clock.dart';
import '../../core/progress/achievements.dart';
import '../../core/progress/day_key.dart';
import '../../core/progress/streak.dart';
import '../../data/user/user_data_repository.dart';

/// Tipos de atividade que contam um dia na sequência.
abstract final class ActivityKind {
  static const chapter = 'chapter';
  static const devotional = 'devotional';
  static const plan = 'plan';
}

/// Junta leitura, dia de atividade e conquistas.
class ProgressService {
  ProgressService(this._repo, this._clock);
  final UserDataRepository _repo;
  final Clock _clock;

  /// Marca o capítulo como lido, conta o dia de hoje e devolve as conquistas
  /// liberadas agora (vazio se nenhuma nova).
  Future<Set<AchievementCode>> completeChapter(ChapterPos p) async {
    await _repo.setChapterRead(p.book, p.chapter, true);
    return recordActivity(ActivityKind.chapter);
  }

  /// Desmarca o capítulo. O dia de atividade e as conquistas continuam:
  /// a pessoa nunca perde o que já conquistou.
  Future<void> uncompleteChapter(ChapterPos p) =>
      _repo.setChapterRead(p.book, p.chapter, false);

  /// Conta o dia de hoje para [kind] e libera conquistas novas.
  Future<Set<AchievementCode>> recordActivity(String kind) async {
    final today = dayKey(_clock.now());
    await _repo.addActivity(today, kind);
    final read = await _repo.watchReadChapterIndexes().first;
    final streak = computeStreak(await _repo.watchActiveDays().first, today);
    final unlocked = <AchievementCode>{};
    for (final a in earnedAchievements(
      readChapterIndexes: read,
      streak: streak,
    )) {
      if (await _repo.unlockAchievement(a.name)) unlocked.add(a);
    }
    return unlocked;
  }
}
