import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/user/user_data_repository.dart';
import '../progress/progress_providers.dart';
import 'plan_service.dart';

final planServiceProvider = FutureProvider<PlanService>(
  (ref) async => PlanService(
    await ref.watch(userDataRepositoryProvider.future),
    await ref.watch(progressServiceProvider.future),
  ),
);

/// Inscrições ativas, a mais recente primeiro.
final activeEnrollmentsProvider = StreamProvider<List<PlanEnrollmentRow>>((
  ref,
) async* {
  final repo = await ref.watch(userDataRepositoryProvider.future);
  yield* repo.watchActiveEnrollments();
});

/// Dias concluídos de uma inscrição.
final planDaysDoneProvider = StreamProvider.autoDispose
    .family<Set<int>, String>((ref, enrollmentId) async* {
      final repo = await ref.watch(userDataRepositoryProvider.future);
      yield* repo.watchPlanDaysDone(enrollmentId);
    });
