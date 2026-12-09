import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/bible/bible_ref.dart';
import '../../core/bible/chapter_nav.dart';
import '../../core/clock.dart';
import '../../core/current_day.dart';
import '../../core/plans/basic_plans.dart';
import '../../core/plans/plan_progress.dart';
import '../../core/plans/topical_ids.dart';
import '../../l10n/app_localizations.dart';
import '../account/protect_progress_card.dart';
import '../notifications/notification_settings_screen.dart';
import '../listen/listen_sources.dart';
import '../listen/read_aloud_controller.dart';
import '../plans/plan_providers.dart';
import '../plans/plan_texts.dart';
import '../progress/streak_card.dart';
import '../settings/reader_settings.dart';
import '../spurgeon/spurgeon_screen.dart';
import '../supporter/supporter_gate.dart';
import '../supporter/supporter_invite_card.dart';
import '../supporter/supporter_providers.dart';
import 'today_providers.dart';
import 'verse_of_day_card.dart';

/// "Bom dia" (5–11h), "Boa tarde" (12–17h) ou "Boa noite", pela hora local.
String greeting(AppLocalizations l, DateTime now) {
  if (now.hour >= 5 && now.hour < 12) return l.goodMorning;
  if (now.hour >= 12 && now.hour < 18) return l.goodAfternoon;
  return l.goodEvening;
}

/// Aba Hoje: saudação, sequência, versículo do dia, devocional, plano atual
/// e "continuar leitura".
class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final now = ref.watch(clockProvider).now();
    return Scaffold(
      appBar: AppBar(title: Text(greeting(l, now))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          StreakCard(onTap: () => context.go('/eu/progresso')),
          const SizedBox(height: 12),
          const VerseOfDayCard(),
          const NotificationInviteCard(),
          const ProtectProgressCard(),
          const SizedBox(height: 12),
          const _DevotionalCard(),
          const SizedBox(height: 12),
          const SpurgeonCard(),
          const SizedBox(height: 12),
          const _PlanCard(),
          const SizedBox(height: 12),
          const _ContinueReadingCard(),
          const SizedBox(height: 12),
          const _ListenCard(),
          const SupporterInviteCard(),
        ],
      ),
    );
  }
}

class _DevotionalCard extends ConsumerWidget {
  const _DevotionalCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final devotional = ref.watch(todayDevotionalProvider);
    final read = ref.watch(devotionalReadTodayProvider).value ?? false;
    final d = devotional.value;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: d == null ? null : () => context.go('/hoje/devocional'),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.devotionalOfDay, style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              if (devotional.isLoading)
                const SizedBox(height: 32)
              else if (d == null)
                Text(l.devotionalComingSoon)
              else ...[
                Text(d.title, style: theme.textTheme.headlineSmall),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (read) ...[
                      Icon(
                        Icons.check_circle,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(l.readToday, style: theme.textTheme.titleSmall),
                    ] else
                      FilledButton(
                        onPressed: () => context.go('/hoje/devocional'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(120, 56),
                        ),
                        child: Text(l.readNow),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PlanCard extends ConsumerWidget {
  const _PlanCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final enrollments = ref.watch(activeEnrollmentsProvider).value;
    // Sem Apoiador, um plano grátis em andamento vem antes de um por tema
    // (que estaria trancado): nada do grátis muda quando a assinatura vence.
    final current = ref.watch(isSupporterProvider)
        ? enrollments?.firstOrNull
        : enrollments
                  ?.where((e) => topicalPlanIdOf(e.planId) == null)
                  .firstOrNull ??
              enrollments?.firstOrNull;
    final topical = current == null ? null : topicalPlanIdOf(current.planId);
    if (current != null && topical != null) {
      return _TopicalPlanCard(planId: topical, enrollmentId: current.id);
    }
    final planId = current == null ? null : planIdFromName(current.planId);

    if (current == null || planId == null) {
      return Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 8,
          ),
          leading: const Icon(Icons.event_note),
          title: Text(l.choosePlan),
          subtitle: Text(l.choosePlanHint),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.go('/planos'),
        ),
      );
    }
    final plan = planById(planId);
    final done = ref.watch(planDaysDoneProvider(current.id)).value ?? const {};
    final next = nextDayToRead(done, plan.days);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.currentPlan, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(planTitle(l, planId), style: theme.textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(
              next == null ? l.planFinishedShort : l.planDayOf(next, plan.days),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => context.go(
                next == null
                    ? '/planos/${planId.name}'
                    : '/planos/${planId.name}/dia/$next',
              ),
              style: FilledButton.styleFrom(minimumSize: const Size(120, 56)),
              child: Text(
                next == null ? planTitle(l, planId) : l.readPlanDay(next),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Plano por tema atual na aba Hoje (com cadeado se a assinatura venceu).
class _TopicalPlanCard extends ConsumerWidget {
  const _TopicalPlanCard({required this.planId, required this.enrollmentId});
  final String planId;
  final String enrollmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final plan = ref.watch(topicalPlanProvider(planId)).value;
    if (plan == null) return const SizedBox.shrink();
    final done =
        ref.watch(planDaysDoneProvider(enrollmentId)).value ?? const {};
    final next = nextDayToRead(done, plan.days.length);
    final base = '/planos/tema/$planId';
    return Card(
      key: const ValueKey('plan-card'),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(plan.title, style: theme.textTheme.titleLarge),
                ),
                const SupporterLock(),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              next == null
                  ? l.planFinishedShort
                  : l.planDayOf(next, plan.days.length),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () async {
                final ok = await ensureSupporter(
                  context,
                  ref,
                  SupporterExtra.topicalPlans,
                );
                if (ok && context.mounted) {
                  context.go(next == null ? base : '$base/dia/$next');
                }
              },
              style: FilledButton.styleFrom(minimumSize: const Size(120, 56)),
              child: Text(next == null ? plan.title : l.readPlanDay(next)),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContinueReadingCard extends ConsumerWidget {
  const _ContinueReadingCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final pos = ref.watch(readerSettingsProvider.select((s) => s.lastPosition));
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 8,
            ),
            leading: const Icon(Icons.menu_book),
            title: Text(
              l.continueReading(
                format(BibleRef(pos.book, pos.chapter, null, null)),
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/biblia'),
          ),
          // Atalho visível para o culto: tela acesa e letra grande.
          ListTile(
            key: const ValueKey('today-worship'),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 8,
            ),
            leading: const Icon(Icons.church_outlined),
            title: Text(l.worshipMode),
            subtitle: Text(l.worshipShortcutHint),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/culto'),
          ),
        ],
      ),
    );
  }
}

/// "Ouvir": o devocional de hoje (se houver) e o capítulo onde parou.
/// Enquanto uma fonte toca, o botão dela vira "Pausar".
class _ListenCard extends ConsumerWidget {
  const _ListenCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final d = ref.watch(todayDevotionalProvider).value;
    final monthDay = ref.watch(currentDayProvider).substring(5);
    final pos = ref.watch(readerSettingsProvider.select((s) => s.lastPosition));
    final chapter = ChapterPos(pos.book, pos.chapter);
    final actions = ref.read(listenActionsProvider);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: Text(l.listen, style: theme.textTheme.titleMedium),
            ),
            if (d != null)
              _ListenTile(
                sourceId: devotionalSourceId(monthDay),
                label: l.listenDevotional,
                onTap: () => actions.toggleDevotional(monthDay, d),
              ),
            _ListenTile(
              sourceId: chapterSourceId(chapter),
              label: l.listenTo(
                format(BibleRef(pos.book, pos.chapter, null, null)),
              ),
              onTap: () => actions.toggleChapter(chapter),
            ),
          ],
        ),
      ),
    );
  }
}

class _ListenTile extends ConsumerWidget {
  const _ListenTile({
    required this.sourceId,
    required this.label,
    required this.onTap,
  });

  final String sourceId;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(readAloudProvider);
    final playing = s.sourceId == sourceId && s.status == ListenStatus.playing;
    return ListTile(
      minTileHeight: 56,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      leading: Icon(playing ? Icons.pause_circle : Icons.play_circle),
      title: Text(playing ? l.pauseVoice : label),
      onTap: onTap,
    );
  }
}
