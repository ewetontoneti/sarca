import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../notifications/notification_settings.dart';
import '../notifications/notifier_port.dart';
import '../settings/reader_settings.dart';
import 'welcome_state.dart';

/// Boas-vindas da 1ª abertura, em 3 passos, todos puláveis:
/// 1) tamanho da letra; 2) versículo do dia; 3) entrar com a conta.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  static const _steps = 3;
  final _pages = PageController();
  int _step = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() {
    if (_step == _steps - 1) return _finish('/hoje');
    setState(() => _step++);
    _pages.animateToPage(
      _step,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  /// Liga o versículo do dia e pede a permissão (mesma ordem do convite da
  /// aba Hoje). Negada ou não, segue para o próximo passo.
  Future<void> _acceptVerse() async {
    ref
        .read(notificationSettingsProvider.notifier)
        .answerInvite(accepted: true);
    await ref.read(notifierProvider).requestPermission();
    ref.invalidate(notificationPermissionProvider);
    if (mounted) _next();
  }

  void _finish(String to) {
    ref.read(welcomeDoneProvider.notifier).finish();
    context.go(to);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
                onPressed: () => _finish('/hoje'),
                child: Text(l.welcomeSkip),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _FontStep(onNext: _next),
                  _Step(
                    title: l.welcomeVerseTitle,
                    text: l.welcomeVerseText,
                    actions: [
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(56),
                        ),
                        onPressed: _acceptVerse,
                        child: Text(l.welcomeVerseYes),
                      ),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(56),
                        ),
                        onPressed: () {
                          ref
                              .read(notificationSettingsProvider.notifier)
                              .answerInvite(accepted: false);
                          _next();
                        },
                        child: Text(l.welcomeVerseNo),
                      ),
                    ],
                  ),
                  _Step(
                    title: l.welcomeAccountTitle,
                    text: l.welcomeAccountText,
                    actions: [
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(56),
                        ),
                        onPressed: () => _finish('/boas-vindas/entrar'),
                        child: Text(l.welcomeSignIn),
                      ),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(56),
                        ),
                        onPressed: () => _finish('/hoje'),
                        child: Text(l.welcomeStart),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Semantics(
                label: l.welcomeStepOf(_step + 1, _steps),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < _steps; i++)
                      Container(
                        width: 10,
                        height: 10,
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i == _step
                              ? theme.colorScheme.primary
                              : theme.colorScheme.outlineVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Um passo: título, texto e os botões embaixo. Rola se a letra for grande.
class _Step extends StatelessWidget {
  const _Step({
    required this.title,
    required this.text,
    required this.actions,
    this.extra,
  });

  final String title;
  final String text;
  final Widget? extra;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      children: [
        Text(title, style: theme.textTheme.headlineMedium),
        const SizedBox(height: 16),
        Text(text, style: theme.textTheme.bodyLarge),
        if (extra != null) ...[const SizedBox(height: 24), extra!],
        const SizedBox(height: 32),
        for (final a in actions) ...[a, const SizedBox(height: 12)],
      ],
    );
  }
}

/// Passo 1: escolher o tamanho da letra vendo um versículo.
class _FontStep extends ConsumerWidget {
  const _FontStep({required this.onNext});

  final VoidCallback onNext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final size = ref.watch(readerSettingsProvider.select((s) => s.fontSize));
    final n = ref.read(readerSettingsProvider.notifier);
    final theme = Theme.of(context);
    return _Step(
      title: l.welcomeTitle,
      text: l.welcomeFontText,
      extra: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                l.welcomeFontSample,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontSize: size,
                  height: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filledTonal(
                tooltip: l.decreaseFont,
                iconSize: 32,
                constraints: const BoxConstraints(minWidth: 64, minHeight: 64),
                onPressed: size > kMinFontSize ? n.decrease : null,
                icon: const Icon(Icons.text_decrease),
              ),
              const SizedBox(width: 32),
              IconButton.filledTonal(
                tooltip: l.increaseFont,
                iconSize: 32,
                constraints: const BoxConstraints(minWidth: 64, minHeight: 64),
                onPressed: size < kMaxFontSize ? n.increase : null,
                icon: const Icon(Icons.text_increase),
              ),
            ],
          ),
        ],
      ),
      actions: [
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
          onPressed: onNext,
          child: Text(l.welcomeContinue),
        ),
      ],
    );
  }
}
