import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/content/topical_plan.dart';
import '../../core/current_day.dart';
import '../../core/plans/plan_progress.dart';
import '../../core/plans/topical_ids.dart';
import '../../data/user/user_data_repository.dart';
import '../../l10n/app_localizations.dart';
import 'plan_providers.dart';

/// Inscrição ativa no plano por tema [planId], ou null.
PlanEnrollmentRow? activeTopicalEnrollment(WidgetRef ref, String planId) => ref
    .watch(activeEnrollmentsProvider)
    .value
    ?.where((e) => e.planId == topicalEnrollmentId(planId))
    .firstOrNull;

/// Volta para a aba Planos quando o id não existe.
Widget topicalNotFound(BuildContext context) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (context.mounted) context.go('/planos');
  });
  return Scaffold(
    appBar: AppBar(),
    body: Center(child: Text(AppLocalizations.of(context).planNotFound)),
  );
}

/// Detalhe de um plano por tema: introdução, começar, progresso e dias.
class TopicalPlanDetailScreen extends ConsumerWidget {
  const TopicalPlanDetailScreen({super.key, required this.planId});
  final String planId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(topicalPlanProvider(planId));
    final plan = async.value;
    if (plan == null) {
      return async.isLoading
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : topicalNotFound(context);
    }
    return _Detail(plan: plan);
  }
}

class _Detail extends ConsumerWidget {
  const _Detail({required this.plan});
  final TopicalPlan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final days = plan.days.length;
    final enrollment = activeTopicalEnrollment(ref, plan.id);
    final done = enrollment == null
        ? const <int>{}
        : ref.watch(planDaysDoneProvider(enrollment.id)).value ?? const {};
    final next = nextDayToRead(done, days);
    final base = '/planos/tema/${plan.id}';
    return Scaffold(
      appBar: AppBar(title: Text(plan.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          if (enrollment == null) ...[
            Text(l.planDays(days), style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(plan.intro, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 24),
            Center(
              child: FilledButton(
                style: _bigButton,
                onPressed: () async {
                  final repo = await ref.read(
                    userDataRepositoryProvider.future,
                  );
                  await repo.startPlan(
                    topicalEnrollmentId(plan.id),
                    ref.read(currentDayProvider),
                  );
                },
                child: Text(l.startToday),
              ),
            ),
          ] else ...[
            Text(
              next == null
                  ? l.planFinished
                  : l.planProgress(
                      next,
                      days,
                      (done.length * 100 / days).floor(),
                    ),
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: done.isEmpty ? 0 : (done.length / days).clamp(0.02, 1.0),
              minHeight: 10,
              borderRadius: BorderRadius.circular(5),
            ),
            if (next != null) ...[
              const SizedBox(height: 16),
              Center(
                child: FilledButton(
                  style: _bigButton,
                  onPressed: () => context.go('$base/dia/$next'),
                  child: Text(l.readPlanDay(next)),
                ),
              ),
            ],
            const SizedBox(height: 16),
            for (var d = 1; d <= days; d++)
              ListTile(
                minTileHeight: 56,
                leading: Icon(
                  done.contains(d) ? Icons.check_circle : Icons.circle_outlined,
                  color: done.contains(d) ? theme.colorScheme.primary : null,
                  semanticLabel: done.contains(d) ? l.readSemantics : null,
                ),
                title: Text(l.dayN(d)),
                subtitle: Text(plan.days[d - 1].refs.join(' · ')),
                onTap: () => context.go('$base/dia/$d'),
              ),
            const SizedBox(height: 16),
            Center(
              child: TextButton.icon(
                style: TextButton.styleFrom(minimumSize: const Size(200, 56)),
                icon: const Icon(Icons.logout),
                label: Text(l.leavePlan),
                onPressed: () => _confirmLeave(context, ref, enrollment.id),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmLeave(
    BuildContext context,
    WidgetRef ref,
    String enrollmentId,
  ) async {
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.leavePlanConfirm),
        content: Text(l.leavePlanKeeps),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(c).pop(true),
            child: Text(l.leavePlan),
          ),
        ],
      ),
    );
    if (ok ?? false) {
      final repo = await ref.read(userDataRepositoryProvider.future);
      await repo.leavePlan(enrollmentId);
    }
  }
}

final _bigButton = FilledButton.styleFrom(
  minimumSize: const Size(240, 56),
  textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
  enableFeedback: false,
);
