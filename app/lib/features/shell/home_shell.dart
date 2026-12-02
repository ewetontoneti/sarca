import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../listen/player_bar.dart';
import '../listen/read_aloud_controller.dart';
import '../reader/reader_providers.dart';

/// Casca com a barra inferior: Hoje · Bíblia · Planos · Eu.
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    listenForNoVoice(context, ref);
    final listening = ref.watch(readAloudProvider.select((s) => s.active));
    return Scaffold(
      body: shell,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (listening) const PlayerBar(),
          NavigationBar(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: (i) {
              // Trocar de aba encerra o "voltar para a lista/busca" do leitor.
              ref.read(readerReturnProvider.notifier).clear();
              shell.goBranch(i, initialLocation: i == shell.currentIndex);
            },
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.wb_sunny_outlined),
                selectedIcon: const Icon(Icons.wb_sunny),
                label: l.tabToday,
              ),
              NavigationDestination(
                icon: const Icon(Icons.menu_book_outlined),
                selectedIcon: const Icon(Icons.menu_book),
                label: l.tabBible,
              ),
              NavigationDestination(
                icon: const Icon(Icons.event_note_outlined),
                selectedIcon: const Icon(Icons.event_note),
                label: l.tabPlans,
              ),
              NavigationDestination(
                icon: const Icon(Icons.person_outline),
                selectedIcon: const Icon(Icons.person),
                label: l.tabMe,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
