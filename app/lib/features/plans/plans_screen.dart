import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/plans/basic_plans.dart';
import '../../core/content/topical_plan.dart';
import '../../core/plans/topical_ids.dart';
import '../../l10n/app_localizations.dart';
import '../supporter/supporter_gate.dart';
import 'plan_providers.dart';
import 'plan_texts.dart';

/// Aba Planos: os 4 planos básicos (grátis) e os planos por tema (Apoiador),
/// com progresso quando há inscrição.
class PlansScreen extends ConsumerWidget {
  const PlansScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final active = ref.watch(activeEnrollmentsProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(title: Text(l.tabPlans)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          for (final plan in kBasicPlans)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _PlanTile(
                plan: plan,
                enrollmentId: active
                    .where((e) => e.planId == plan.id.name)
                    .firstOrNull
                    ?.id,
              ),
            ),
          const SizedBox(height: 12),
          Text(
            l.topicalPlansTitle,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          for (final p
              in ref.watch(topicalPlansProvider).value ?? const <TopicalPlan>[])
            _TopicalTile(
              plan: p,
              enrollmentId: active
                  .where((e) => e.planId == topicalEnrollmentId(p.id))
                  .firstOrNull
                  ?.id,
            ),
        ],
      ),
    );
  }
}

class _TopicalTile extends ConsumerWidget {
  const _TopicalTile({required this.plan, required this.enrollmentId});
  final TopicalPlan plan;
  final String? enrollmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final id = enrollmentId;
    final days = plan.days.length;
    final done = id == null
        ? null
        : ref.watch(planDaysDoneProvider(id)).value ?? const <int>{};
    return Card(
      key: ValueKey('topical-${plan.id}'),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        minTileHeight: 64,
        title: Text(plan.title),
        subtitle: done == null
            ? Text(l.planDays(days))
            : Padding(
                padding: const EdgeInsets.only(top: 6),
                child: LinearProgressIndicator(
                  value: done.isEmpty
                      ? 0
                      : (done.length / days).clamp(0.02, 1.0),
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
        trailing: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [SupporterLock(), Icon(Icons.chevron_right)],
        ),
        onTap: () async {
          if (await ensureSupporter(
                context,
                ref,
                SupporterExtra.topicalPlans,
              ) &&
              context.mounted) {
            context.go('/planos/tema/${plan.id}');
          }
        },
      ),
    );
  }
}

class _PlanTile extends ConsumerWidget {
  const _PlanTile({required this.plan, required this.enrollmentId});
  final ReadingPlan plan;
  final String? enrollmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final id = enrollmentId;
    final done = id == null
        ? null
        : ref.watch(planDaysDoneProvider(id)).value ?? const <int>{};
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go('/planos/${plan.id.name}'),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      planTitle(l, plan.id),
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              const SizedBox(height: 4),
              Text(l.planDays(plan.days)),
              const SizedBox(height: 8),
              Text(
                planDescription(l, plan.id),
                style: theme.textTheme.bodyMedium,
              ),
              if (done != null) ...[
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: done.isEmpty
                      ? 0
                      : (done.length / plan.days).clamp(0.02, 1.0),
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
