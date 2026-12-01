import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/about/credits_screen.dart';
import '../features/progress/marks_list_screen.dart';
import '../features/progress/progress_screen.dart';
import '../features/reader/book_picker_screen.dart';
import '../features/reader/chapter_picker_screen.dart';
import '../features/reader/reader_screen.dart';
import '../features/search/search_screen.dart';
import '../features/settings/reader_settings_screen.dart';
import '../features/shell/home_shell.dart';
import '../features/shell/me_screen.dart';
import '../features/shell/plans_placeholder.dart';
import '../features/today/devotional_screen.dart';
import '../features/today/today_screen.dart';
import '../features/worship/worship_mode_screen.dart';
import 'bible/books.dart';
import 'theme/sarca_theme.dart';

/// Rotas do app. Abas: /hoje, /biblia, /planos, /eu.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/hoje',
    routes: [
      GoRoute(
        path: '/culto',
        builder: (_, _) => const WorshipModeScreen(),
        routes: [
          GoRoute(
            path: 'livros',
            builder: (_, _) => Theme(
              data: sarcaDarkTheme(),
              child: BookPickerScreen(
                onBook: (context, b) => context.go('/culto/livros/${b.number}'),
                closeTo: '/culto',
              ),
            ),
            routes: [
              GoRoute(
                path: ':book',
                builder: (_, state) => Theme(
                  data: sarcaDarkTheme(),
                  child: ChapterPickerScreen(
                    book: _bookFrom(state),
                    returnTo: '/culto',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/hoje',
                builder: (_, _) => const TodayScreen(),
                routes: [
                  GoRoute(
                    path: 'devocional',
                    builder: (_, _) => const DevotionalScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/biblia',
                builder: (_, _) => const ReaderScreen(),
                routes: [
                  GoRoute(
                    path: 'busca',
                    builder: (_, _) => const SearchScreen(),
                  ),
                  GoRoute(
                    path: 'livros',
                    builder: (_, _) => const BookPickerScreen(),
                    routes: [
                      GoRoute(
                        path: ':book',
                        builder: (_, state) =>
                            ChapterPickerScreen(book: _bookFrom(state)),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/planos',
                builder: (_, _) => const PlansPlaceholder(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/eu',
                builder: (_, _) => const MeScreen(),
                routes: [
                  GoRoute(
                    path: 'leitura',
                    builder: (_, _) => const ReaderSettingsScreen(),
                  ),
                  GoRoute(
                    path: 'creditos',
                    builder: (_, _) => const CreditsScreen(),
                  ),
                  GoRoute(
                    path: 'progresso',
                    builder: (_, _) => const ProgressScreen(),
                  ),
                  GoRoute(
                    path: 'marcas/:kind',
                    redirect: (_, state) =>
                        markKindFromPath(state.pathParameters['kind']) == null
                        ? '/eu'
                        : null,
                    builder: (_, state) => MarksListScreen(
                      kind: markKindFromPath(state.pathParameters['kind'])!,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

/// Livro do parâmetro `:book` (1..66); Gênesis se inválido.
Book _bookFrom(GoRouterState state) {
  final n = int.tryParse(state.pathParameters['book'] ?? '');
  return n != null && n >= 1 && n <= 66 ? bookByNumber(n) : kBooks.first;
}
