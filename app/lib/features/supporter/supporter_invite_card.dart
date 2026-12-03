import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import 'offer_throttle.dart';
import 'supporter_providers.dart';

/// Convite discreto no fim da aba Hoje, pela regra do [OfferThrottle]
/// (nunca na 1ª semana; no máximo 1 vez a cada 7 dias). Conta como exibido
/// assim que aparece.
class SupporterInviteCard extends ConsumerStatefulWidget {
  const SupporterInviteCard({super.key});

  @override
  ConsumerState<SupporterInviteCard> createState() =>
      _SupporterInviteCardState();
}

class _SupporterInviteCardState extends ConsumerState<SupporterInviteCard> {
  late bool _visible;

  @override
  void initState() {
    super.initState();
    _visible =
        !ref.read(isSupporterProvider) &&
        ref.read(offerThrottleProvider).canShowPassive();
    if (_visible) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => ref.read(offerThrottleProvider).markShown(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible || ref.watch(isSupporterProvider)) {
      return const SizedBox.shrink();
    }
    final l = AppLocalizations.of(context);
    return Padding(
      key: const ValueKey('supporter-invite'),
      padding: const EdgeInsets.only(top: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.supporterInviteTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(l.supporterInviteBody),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(96, 56),
                    ),
                    onPressed: () => context.push('/apoiador'),
                    child: Text(l.supporterInviteOpen),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(96, 56),
                    ),
                    onPressed: () => setState(() => _visible = false),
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
