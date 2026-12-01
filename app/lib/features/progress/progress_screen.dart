import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/progress/achievements.dart';
import '../../core/progress/reading_progress.dart';
import '../../l10n/app_localizations.dart';
import 'progress_providers.dart';
import 'progress_texts.dart';

/// Meu progresso: sequência, % lida, capítulos e conquistas.
class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final streak = ref.watch(streakProvider).value;
    final read = ref.watch(readChaptersProvider).value ?? const <int>{};
    final unlocked = ref.watch(achievementsProvider).value ?? const {};
    final fraction = percentRead(read);

    return Scaffold(
      appBar: AppBar(title: Text(l.myProgress)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.local_fire_department,
                        color: theme.colorScheme.primary,
                        size: 32,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l.streakDays(streak?.current ?? 0),
                          style: theme.textTheme.headlineSmall,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(l.bestStreak(streak?.best ?? 0)),
                  if (streak?.graceUsedThisWeek ?? false) ...[
                    const SizedBox(height: 8),
                    Text(
                      l.graceUsed,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(l.graceExplain, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    percentReadLabel(context, fraction),
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: fraction,
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  const SizedBox(height: 8),
                  Text(l.chaptersRead(read.length)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(l.achievementsTitle, style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          for (final a in AchievementCode.values)
            _AchievementTile(code: a, done: unlocked.containsKey(a.name)),
        ],
      ),
    );
  }
}

class _AchievementTile extends StatelessWidget {
  const _AchievementTile({required this.code, required this.done});
  final AchievementCode code;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final title = achievementTitle(l, code);
    final desc = achievementDescription(l, code);
    return Semantics(
      label: '$title, ${done ? l.achievementDone : l.achievementLocked}. $desc',
      excludeSemantics: true,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: done
              ? scheme.primaryContainer
              : scheme.surfaceContainerHighest,
          child: Icon(
            done ? Icons.emoji_events : Icons.lock_outline,
            color: done ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
          ),
        ),
        title: Text(
          title,
          style: TextStyle(color: done ? null : scheme.onSurfaceVariant),
        ),
        subtitle: Text(desc),
      ),
    );
  }
}
