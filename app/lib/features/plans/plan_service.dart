import '../../core/plans/basic_plans.dart';
import '../../core/plans/plan_progress.dart';
import '../../core/progress/achievements.dart';
import '../../data/user/user_data_repository.dart';
import '../progress/progress_service.dart';

/// Concluir e desfazer dias de plano.
class PlanService {
  PlanService(this._repo, this._progress);
  final UserDataRepository _repo;
  final ProgressService _progress;

  /// Marca todos os capítulos do dia como lidos, grava o dia, conta a
  /// sequência e devolve as conquistas liberadas agora.
  Future<Set<AchievementCode>> completeDay(
    String enrollmentId,
    BasicPlanId plan,
    int day,
  ) async {
    for (final p in planDays(plan)[day - 1]) {
      await _repo.setChapterRead(p.book, p.chapter, true);
    }
    await _repo.setPlanDayDone(enrollmentId, day, true);
    return _progress.recordActivity(ActivityKind.plan);
  }

  /// Desfaz o dia. Os capítulos continuam lidos: leitura nunca se perde.
  Future<void> uncompleteDay(String enrollmentId, int day) =>
      _repo.setPlanDayDone(enrollmentId, day, false);

  /// Conclui um dia de plano por tema: grava o dia e conta a sequência.
  /// Não marca capítulos como lidos (as passagens são trechos).
  Future<Set<AchievementCode>> completeTopicalDay(
    String enrollmentId,
    int day,
  ) async {
    await _repo.setPlanDayDone(enrollmentId, day, true);
    return _progress.recordActivity(ActivityKind.plan);
  }

  /// Se todos os [days] dias do plano por tema foram concluídos.
  Future<bool> isTopicalFinished(String enrollmentId, int days) async {
    final done = await _repo.watchPlanDaysDone(enrollmentId).first;
    return nextDayToRead(done, days) == null;
  }

  /// Se todos os dias do plano já foram concluídos (lê direto do banco,
  /// sem depender de um stream que pode ainda não ter emitido).
  Future<bool> isFinished(String enrollmentId, BasicPlanId plan) async {
    final done = await _repo.watchPlanDaysDone(enrollmentId).first;
    return nextDayToRead(done, planById(plan).days) == null;
  }
}
