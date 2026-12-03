import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/clock.dart';
import '../../l10n/app_localizations.dart';
import '../progress/progress_providers.dart';
import '../settings/reader_settings.dart';
import 'account_providers.dart';

/// Convidar a entrar numa conta? Só quem não entrou, já usa o app (3
/// aberturas ou 7 dias seguidos), recusou menos de 2 vezes e não recusou nos
/// últimos 14 dias.
bool shouldInviteToProtect({
  required int sessions,
  required int streak,
  required DateTime? dismissedAt,
  required int dismissCount,
  required bool signedIn,
  required DateTime now,
}) {
  if (signedIn) return false;
  if (sessions < 3 && streak < 7) return false;
  if (dismissCount >= 2) return false;
  return dismissedAt == null ||
      now.difference(dismissedAt) >= const Duration(days: 14);
}

/// Quantas vezes o app foi aberto (`app.sessions`).
class SessionCount extends Notifier<int> {
  static const key = 'app.sessions';

  @override
  int build() => ref.read(sharedPreferencesProvider).getInt(key) ?? 0;

  /// Ao abrir o app, e ao voltar depois de 30 min ou mais fora.
  void opened() {
    state = state + 1;
    ref.read(sharedPreferencesProvider).setInt(key, state);
  }
}

final sessionCountProvider = NotifierProvider<SessionCount, int>(
  SessionCount.new,
);

typedef ProtectDismissal = ({DateTime? at, int count});

class ProtectDismissNotifier extends Notifier<ProtectDismissal> {
  @override
  ProtectDismissal build() {
    final p = ref.read(sharedPreferencesProvider);
    return (
      at: DateTime.tryParse(p.getString('protect.dismissedAt') ?? ''),
      count: p.getInt('protect.dismissCount') ?? 0,
    );
  }

  void dismiss() {
    final p = ref.read(sharedPreferencesProvider);
    state = (at: ref.read(clockProvider).now(), count: state.count + 1);
    p.setString('protect.dismissedAt', state.at!.toIso8601String());
    p.setInt('protect.dismissCount', state.count);
  }
}

final protectDismissProvider =
    NotifierProvider<ProtectDismissNotifier, ProtectDismissal>(
      ProtectDismissNotifier.new,
    );

/// Cartão "Proteja seu progresso" na aba Hoje.
class ProtectProgressCard extends ConsumerWidget {
  const ProtectProgressCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dismissed = ref.watch(protectDismissProvider);
    final show = shouldInviteToProtect(
      sessions: ref.watch(sessionCountProvider),
      streak: ref.watch(streakProvider).value?.current ?? 0,
      dismissedAt: dismissed.at,
      dismissCount: dismissed.count,
      signedIn: ref.watch(cloudUserProvider).value != null,
      now: ref.watch(clockProvider).now(),
    );
    if (!show) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.cloud_done_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l.consentTitle,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(l.protectBody, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(96, 56),
                    ),
                    onPressed: () => context.go('/eu/conta/consentimento'),
                    child: Text(l.protectButton),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(96, 56),
                    ),
                    onPressed: () =>
                        ref.read(protectDismissProvider.notifier).dismiss(),
                    child: Text(l.notNow),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
