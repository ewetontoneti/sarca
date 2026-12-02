import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/current_day.dart';
import '../../core/plans/basic_plans.dart';
import '../../core/plans/plan_progress.dart';
import '../../data/user/user_data_repository.dart';
import '../../l10n/app_localizations.dart';
import 'plan_providers.dart';
import 'plan_texts.dart';

/// Detalhe de um plano: começar, progresso, lista de dias e sair do plano.
class PlanDetailScreen extends ConsumerWidget {
  const PlanDetailScreen({super.key, required this.plan});
  final BasicPlanId plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final info = planById(plan);
    final enrollment = ref
        .watch(activeEnrollmentsProvider)
        .value
        ?.where((e) => e.planId == plan.name)
        .firstOrNull;

    if (enrollment == null) {
      return Scaffold(
        appBar: AppBar(title: Text(planTitle(l, plan))),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(l.planDays(info.days), style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(planDescription(l, plan), style: theme.textTheme.bodyLarge),
            const SizedBox(height: 24),
            Center(
              child: FilledButton(
                style: _bigButton,
                onPressed: () async {
                  final repo = await ref.read(
                    userDataRepositoryProvider.future,
                  );
                  await repo.startPlan(plan.name, ref.read(currentDayProvider));
                },
                child: Text(l.startToday),
              ),
            ),
          ],
        ),
      );
    }

    final done =
        ref.watch(planDaysDoneProvider(enrollment.id)).value ?? const {};
    final next = nextDayToRead(done, info.days);
    final percent = (done.length * 100 / info.days).floor();
    return Scaffold(
      appBar: AppBar(title: Text(planTitle(l, plan))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Text(
            next == null
                ? l.planFinished
                : l.planProgress(next, info.days, percent),
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: done.isEmpty
                ? 0
                : (done.length / info.days).clamp(0.02, 1.0),
            minHeight: 10,
            borderRadius: BorderRadius.circular(5),
          ),
          if (next != null) ...[
            const SizedBox(height: 16),
            Center(
              child: FilledButton(
                style: _bigButton,
                onPressed: () => context.go('/planos/${plan.name}/dia/$next'),
                child: Text(l.readPlanDay(next)),
              ),
            ),
          ],
          const SizedBox(height: 16),
          for (var d = 1; d <= info.days; d++)
            Semantics(
              label: done.contains(d)
                  ? '${l.dayN(d)}, ${l.readSemantics}, ${_passages(plan, d)}'
                  : null,
              excludeSemantics: done.contains(d),
              button: true,
              child: ListTile(
                minTileHeight: 56,
                leading: Icon(
                  done.contains(d) ? Icons.check_circle : Icons.circle_outlined,
                  color: done.contains(d) ? theme.colorScheme.primary : null,
                ),
                title: Text(l.dayN(d)),
                subtitle: Text(_passages(plan, d)),
                onTap: () => context.go('/planos/${plan.name}/dia/$d'),
              ),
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

  static final _bigButton = FilledButton.styleFrom(
    minimumSize: const Size(240, 56),
    textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
    enableFeedback: false,
  );
}

/// "Salmos 1–4, Provérbios 1" — resumo das passagens do dia.
String _passages(BasicPlanId plan, int day) =>
    passagesLabel(planDays(plan)[day - 1]);
