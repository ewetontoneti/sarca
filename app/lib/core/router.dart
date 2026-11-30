import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/settings/reader_settings_screen.dart';
import '../features/shell/home_shell.dart';
import '../features/shell/me_screen.dart';
import '../features/shell/plans_placeholder.dart';
import '../features/shell/today_placeholder.dart';

/// Rotas do app. Abas: /hoje, /biblia, /planos, /eu.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/hoje',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/hoje', builder: (_, _) => const TodayPlaceholder()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/biblia', builder: (_, _) => const Placeholder()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/planos', builder: (_, _) => const PlansPlaceholder()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/eu',
              builder: (_, _) => const MeScreen(),
              routes: [
                GoRoute(
                    path: 'leitura',
                    builder: (_, _) => const ReaderSettingsScreen()),
              ],
            ),
          ]),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
