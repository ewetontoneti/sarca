import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/progress/reading_progress.dart';
import '../../data/user/user_data_repository.dart';
import '../../l10n/app_localizations.dart';
import '../progress/marks_list_screen.dart';
import '../progress/progress_providers.dart';
import '../progress/progress_texts.dart';

/// Aba Eu: progresso, marcas, ajustes e informações.
class MeScreen extends ConsumerWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    ListTile marks(MarkKind kind, IconData icon, String title) => ListTile(
      leading: Icon(icon),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.go('/eu/marcas/${kMarkKindPaths[kind]}'),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l.tabMe)),
      body: ListView(
        children: [
          const _ProgressCard(),
          marks(MarkKind.highlight, Icons.format_color_fill, l.highlightsTitle),
          marks(MarkKind.note, Icons.edit_note, l.notesTitle),
          marks(MarkKind.favorite, Icons.star_outline, l.favoritesTitle),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.text_fields),
            title: Text(l.readingSettings),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/eu/leitura'),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(l.creditsTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/eu/creditos'),
          ),
        ],
      ),
    );
  }
}

/// Cartão do topo: sequência de dias e % lida. Abre "Meu progresso".
class _ProgressCard extends ConsumerWidget {
  const _ProgressCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final streak = ref.watch(streakProvider).value;
    final read = ref.watch(readChaptersProvider).value ?? const <int>{};
    final fraction = percentRead(read);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.go('/eu/progresso'),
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
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
                const SizedBox(height: 12),
                Text(percentReadLabel(context, fraction)),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: fraction,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
