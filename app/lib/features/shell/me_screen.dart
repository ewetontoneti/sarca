import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/user/user_data_repository.dart';
import '../../l10n/app_localizations.dart';
import '../prayer/prayer_list_screen.dart';
import '../progress/marks_list_screen.dart';
import '../progress/streak_card.dart';
import '../supporter/subscription_screen.dart';
import '../supporter/supporter_gate.dart';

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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: StreakCard(onTap: () => context.go('/eu/progresso')),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: SupporterBadge(),
            ),
          ),
          marks(MarkKind.highlight, Icons.format_color_fill, l.highlightsTitle),
          marks(MarkKind.note, Icons.edit_note, l.notesTitle),
          marks(MarkKind.favorite, Icons.star_outline, l.favoritesTitle),
          ListTile(
            leading: const Icon(Icons.volunteer_activism_outlined),
            title: Text(l.extraPrayerJournal),
            trailing: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [SupporterLock(), Icon(Icons.chevron_right)],
            ),
            onTap: () => openPrayerJournal(context, ref),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.text_fields),
            title: Text(l.readingSettings),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/eu/leitura'),
          ),
          ListTile(
            leading: const Icon(Icons.palette_outlined),
            title: Text(l.appearanceTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/eu/aparencia'),
          ),
          ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: Text(l.notifications),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/eu/notificacoes'),
          ),
          ListTile(
            leading: const Icon(Icons.cloud_outlined),
            title: Text(l.accountTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/eu/conta'),
          ),
          ListTile(
            leading: const Icon(Icons.workspace_premium_outlined),
            title: Text(l.subscriptionTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/eu/assinatura'),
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
