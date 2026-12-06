import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/cloud_config.dart';
import '../../l10n/app_localizations.dart';
import '../report/report_error.dart';
import 'supporter.dart';
import 'supporter_gate.dart';
import 'supporter_providers.dart';

/// Ofertas da loja, pedidas ao abrir a tela do Apoiador.
final supporterOffersProvider =
    FutureProvider.autoDispose<List<SupporterOffer>>(
      (ref) => ref.watch(billingProvider).offers(),
    );

/// Tela do Apoiador: os 6 extras (o tocado primeiro), os 3 preços com o
/// anual destacado, "Assinar", "Restaurar compra" e como cancelar.
class SupporterScreen extends ConsumerStatefulWidget {
  const SupporterScreen({super.key, this.extra});
  final SupporterExtra? extra;

  @override
  ConsumerState<SupporterScreen> createState() => _SupporterScreenState();
}

class _SupporterScreenState extends ConsumerState<SupporterScreen> {
  SupporterPlan _plan = SupporterPlan.annual;
  bool _busy = false;

  void _snack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/hoje');
    }
  }

  Future<void> _buy() async {
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    final out = await ref.read(supporterProvider.notifier).buy(_plan);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (out) {
      case PurchaseOutcome.success:
        final messenger = ScaffoldMessenger.of(context);
        _close();
        messenger.showSnackBar(SnackBar(content: Text(l.thanksSupporter)));
      case PurchaseOutcome.cancelled:
        break; // A pessoa desistiu: nada a dizer.
      case PurchaseOutcome.pending:
        _snack(l.purchasePending);
      case PurchaseOutcome.unavailable:
        _snack(l.storeUnavailable);
      case PurchaseOutcome.failed || PurchaseOutcome.alreadyOwned:
        _snack(l.purchaseFailed);
    }
  }

  Future<void> _restore() async {
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    final out = await ref.read(supporterProvider.notifier).restore();
    if (!mounted) return;
    setState(() => _busy = false);
    switch (out) {
      case RestoreOutcome.restored:
        final messenger = ScaffoldMessenger.of(context);
        _close();
        messenger.showSnackBar(SnackBar(content: Text(l.restoreDone)));
      case RestoreOutcome.none:
        _snack(l.restoreNone);
      case RestoreOutcome.unavailable:
        _snack(l.storeUnavailable);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final offers = ref.watch(supporterOffersProvider);
    final extras = [
      ?widget.extra,
      for (final e in SupporterExtra.values)
        if (e != widget.extra) e,
    ];
    final list = offers.value ?? const <SupporterOffer>[];
    final available = list.map((o) => o.plan).toSet();
    final plan = available.contains(_plan) || available.isEmpty
        ? _plan
        : list.first.plan;

    return Scaffold(
      appBar: AppBar(title: Text(l.supporterTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(l.supporterIntro, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 8),
          Text(
            l.supporterHelps,
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 12),
          for (final e in extras)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(extraIcon(e), color: theme.colorScheme.primary),
              title: Text(extraTexts(l, e).$1),
              subtitle: Text(extraTexts(l, e).$2),
            ),
          const SizedBox(height: 16),
          if (offers.isLoading)
            const Center(child: CircularProgressIndicator())
          else if (list.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(l.storeUnavailable),
              ),
            )
          else ...[
            RadioGroup<SupporterPlan>(
              groupValue: plan,
              onChanged: (p) {
                if (p != null) setState(() => _plan = p);
              },
              child: Column(
                children: [for (final o in list) _OfferCard(offer: o)],
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
              onPressed: _busy
                  ? null
                  : () {
                      _plan = plan;
                      _buy();
                    },
              child: Text(l.subscribe),
            ),
          ],
          const SizedBox(height: 8),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            onPressed: _busy ? null : _restore,
            child: Text(l.restorePurchase),
          ),
          const SizedBox(height: 8),
          Text(
            defaultTargetPlatform == TargetPlatform.iOS
                ? l.cancelAnytimeIos
                : l.cancelAnytime,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 8),
          Text(
            l.autoRenewNote,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              for (final (label, page) in [
                (l.termsOfUse, 'termos.html'),
                (l.consentPrivacy, 'privacidade.html'),
              ])
                TextButton(
                  onPressed: () => ref.read(urlLauncherProvider)(
                    Uri.parse('$kSiteUrl/$page'),
                  ),
                  child: Text(label),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.offer});
  final SupporterOffer offer;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final annual = offer.plan == SupporterPlan.annual;
    final (name, price) = switch (offer.plan) {
      SupporterPlan.monthly => (l.planMonthly, l.planMonthlyPer(offer.price)),
      SupporterPlan.annual => (l.planAnnual, l.planAnnualPer(offer.price)),
      SupporterPlan.lifetime => (
        l.planLifetime,
        l.planLifetimePer(offer.price),
      ),
    };
    return Card(
      key: ValueKey('offer-${offer.plan.name}'),
      shape: annual
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: theme.colorScheme.primary, width: 2),
            )
          : null,
      child: RadioListTile<SupporterPlan>(
        value: offer.plan,
        title: Row(
          children: [
            Flexible(child: Text(name)),
            if (annual) ...[
              const SizedBox(width: 8),
              Chip(
                label: Text(l.bestPrice),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(price, style: theme.textTheme.titleMedium),
            if (offer.hasTrial) Text(l.freeTrial7),
          ],
        ),
      ),
    );
  }
}
