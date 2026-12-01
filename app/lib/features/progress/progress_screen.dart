import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/progress/achievements.dart';
import '../../l10n/app_localizations.dart';
import 'progress_providers.dart';
import 'progress_texts.dart';
import 'streak_card.dart';

/// Meu progresso: sequência, % lida, capítulos e conquistas.
class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final read = ref.watch(readChaptersProvider).value ?? const <int>{};
    final unlocked = ref.watch(achievementsProvider).value ?? const {};

    return Scaffold(
      appBar: AppBar(title: Text(l.myProgress)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const StreakCard(detailed: true),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(l.graceExplain, style: theme.textTheme.bodyMedium),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: Text(l.chaptersRead(read.length)),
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
