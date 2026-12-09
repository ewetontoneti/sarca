import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/about/credits_screen.dart';
import '../features/notifications/notification_settings_screen.dart';
import '../features/appearance/appearance_screen.dart';
import '../features/prayer/prayer_editor_screen.dart';
import '../features/prayer/prayer_list_screen.dart';
import '../features/progress/marks_list_screen.dart';
import '../features/progress/progress_screen.dart';
import '../features/reader/book_picker_screen.dart';
import '../features/reader/chapter_picker_screen.dart';
import '../features/reader/reader_screen.dart';
import '../features/search/search_screen.dart';
import '../features/settings/reader_settings_screen.dart';
import 'plans/basic_plans.dart';
import '../features/plans/plan_day_screen.dart';
import '../features/plans/plan_detail_screen.dart';
import '../features/plans/plans_screen.dart';
import '../features/plans/topical_plan_day_screen.dart';
import '../features/plans/topical_plan_detail_screen.dart';
import '../features/shell/home_shell.dart';
import '../features/shell/me_screen.dart';
import '../features/spurgeon/spurgeon_screen.dart';
import '../features/supporter/supporter_gate.dart';
import '../features/supporter/supporter_providers.dart';
import '../features/supporter/subscription_screen.dart';
import '../features/supporter/supporter_screen.dart';
import '../features/account/account_screen.dart';
import '../features/account/consent_screen.dart';
import '../features/account/email_sign_in_screen.dart';
import '../features/today/devotional_screen.dart';
import '../features/today/today_screen.dart';
import '../features/worship/worship_mode_screen.dart';
import '../features/welcome/welcome_screen.dart';
import '../features/welcome/welcome_state.dart';
import 'bible/books.dart';
import 'theme/sarca_theme.dart';

/// Rotas do app. Abas: /hoje, /biblia, /planos, /eu.
final routerProvider = Provider<GoRouter>((ref) {
  // Boas-vindas: só na 1ª navegação de uma instalação nova. Depois disso,
  // um toque em aviso ou no widget abre a tela pedida normalmente.
  var welcomeChecked = false;
  final router = GoRouter(
    initialLocation: '/hoje',
    redirect: (_, state) {
      if (welcomeChecked) return null;
      welcomeChecked = true;
      if (ref.read(welcomeDoneProvider)) return null;
      return state.matchedLocation == '/boas-vindas' ? null : '/boas-vindas';
    },
    routes: [
      GoRoute(
        path: '/boas-vindas',
        builder: (_, _) => const WelcomeScreen(),
        routes: [
          GoRoute(
            path: 'entrar',
            builder: (_, _) =>
                const ConsentScreen(returnTo: '/hoje', stayOnCancel: true),
          ),
        ],
      ),
      GoRoute(
        path: '/apoiador',
        builder: (_, state) => SupporterScreen(
          extra: supporterExtraFromName(state.uri.queryParameters['extra']),
        ),
      ),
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
                  GoRoute(
                    path: 'spurgeon',
                    redirect: (_, _) =>
                        supporterOnly(ref, SupporterExtra.spurgeon),
                    builder: (_, _) => const SpurgeonScreen(),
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
                builder: (_, _) => const PlansScreen(),
                routes: [
                  GoRoute(
                    path: 'tema/:id',
                    redirect: (_, _) =>
                        supporterOnly(ref, SupporterExtra.topicalPlans),
                    builder: (_, state) => TopicalPlanDetailScreen(
                      planId: state.pathParameters['id']!,
                    ),
                    routes: [
                      GoRoute(
                        path: 'dia/:day',
                        builder: (_, state) => TopicalPlanDayScreen(
                          planId: state.pathParameters['id']!,
                          day:
                              int.tryParse(state.pathParameters['day'] ?? '') ??
                              0,
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: ':plan',
                    redirect: (_, state) =>
                        _planFrom(state) == null ? '/planos' : null,
                    builder: (_, state) =>
                        PlanDetailScreen(plan: _planFrom(state)!),
                    routes: [
                      GoRoute(
                        path: 'dia/:day',
                        redirect: (_, state) =>
                            _planDayFrom(state) == null ? '/planos' : null,
                        builder: (_, state) => PlanDayScreen(
                          plan: _planFrom(state)!,
                          day: _planDayFrom(state)!,
                        ),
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
                    path: 'notificacoes',
                    builder: (_, _) => const NotificationSettingsScreen(),
                  ),
                  GoRoute(
                    path: 'assinatura',
                    builder: (_, _) => const SubscriptionScreen(),
                  ),
                  GoRoute(
                    path: 'conta',
                    builder: (_, _) => const AccountScreen(),
                    routes: [
                      GoRoute(
                        path: 'consentimento',
                        builder: (_, _) => const ConsentScreen(),
                      ),
                      GoRoute(
                        path: 'email',
                        builder: (_, _) => const EmailSignInScreen(),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'aparencia',
                    builder: (_, _) => const AppearanceScreen(),
                  ),
                  GoRoute(
                    path: 'oracao',
                    builder: (_, _) => const PrayerListScreen(),
                    routes: [
                      GoRoute(
                        path: 'novo',
                        redirect: (_, _) =>
                            supporterOnly(ref, SupporterExtra.prayerJournal),
                        builder: (_, _) => const PrayerEditorScreen(),
                      ),
                      GoRoute(
                        path: ':id',
                        redirect: (_, _) =>
                            supporterOnly(ref, SupporterExtra.prayerJournal),
                        builder: (_, state) =>
                            PrayerEditorScreen(id: state.pathParameters['id']),
                      ),
                    ],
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

/// Rota de um extra: sem Apoiador, vai para a oferta dele.
String? supporterOnly(Ref ref, SupporterExtra extra) =>
    ref.read(isSupporterProvider) ? null : '/apoiador?extra=${extra.name}';

/// Livro do parâmetro `:book` (1..66); Gênesis se inválido.
Book _bookFrom(GoRouterState state) {
  final n = int.tryParse(state.pathParameters['book'] ?? '');
  return n != null && n >= 1 && n <= 66 ? bookByNumber(n) : kBooks.first;
}

BasicPlanId? _planFrom(GoRouterState state) =>
    planIdFromName(state.pathParameters['plan'] ?? '');

/// Dia válido (1..dias do plano) da rota, ou null.
int? _planDayFrom(GoRouterState state) {
  final plan = _planFrom(state);
  final day = int.tryParse(state.pathParameters['day'] ?? '');
  if (plan == null || day == null) return null;
  return day >= 1 && day <= planById(plan).days ? day : null;
}
