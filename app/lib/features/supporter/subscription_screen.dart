import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/clock.dart';
import '../../l10n/app_localizations.dart';
import '../report/report_error.dart';
import 'supporter.dart';
import 'supporter_providers.dart';

/// Página de assinaturas da Play para este app.
final kPlaySubscriptionsUrl = Uri.parse(
  'https://play.google.com/store/account/subscriptions?package=app.sarca.biblia',
);

/// Frase da situação da assinatura.
String subscriptionStatus(AppLocalizations l, Supporter s, DateTime now) {
  if (!isSupporter(s, now)) return l.subNone;
  if (s.lifetime) return l.subLifetime;
  final exp = s.expiresAt;
  if (exp == null) return l.subRenews('—');
  final date = DateFormat('dd/MM/yyyy').format(exp.toLocal());
  if (s.inTrial) return l.subTrial(date);
  return s.willRenew ? l.subRenews(date) : l.subEnds(date);
}

/// Eu → Assinatura: situação, gerenciar/cancelar na Play e restaurar.
class SubscriptionScreen extends ConsumerStatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  ConsumerState<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends ConsumerState<SubscriptionScreen> {
  bool _busy = false;

  Future<void> _restore() async {
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    final out = await ref.read(supporterProvider.notifier).restore();
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(switch (out) {
          RestoreOutcome.restored => l.restoreDone,
          RestoreOutcome.none => l.restoreNone,
          RestoreOutcome.unavailable => l.storeUnavailable,
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final s = ref.watch(supporterProvider);
    final active = ref.watch(isSupporterProvider);
    final now = ref.watch(clockProvider).now();
    const big = Size.fromHeight(56);
    return Scaffold(
      appBar: AppBar(title: Text(l.subscriptionTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Text(
            subscriptionStatus(l, s, now),
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(l.subFreeStays, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 24),
          if (!active)
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: big),
              onPressed: () => context.push('/apoiador'),
              child: Text(l.subKnow),
            )
          else if (!s.lifetime)
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: big),
              onPressed: () =>
                  ref.read(urlLauncherProvider)(kPlaySubscriptionsUrl),
              child: Text(l.subManage),
            ),
          const SizedBox(height: 8),
          TextButton(
            style: TextButton.styleFrom(minimumSize: big),
            onPressed: _busy ? null : _restore,
            child: Text(l.restorePurchase),
          ),
        ],
      ),
    );
  }
}

/// Selo "Apoiador" (só aparece para quem apoia).
class SupporterBadge extends ConsumerWidget {
  const SupporterBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(isSupporterProvider)) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Chip(
      avatar: Icon(
        Icons.local_fire_department,
        color: theme.colorScheme.primary,
      ),
      label: Text(AppLocalizations.of(context).supporterBadge),
    );
  }
}
