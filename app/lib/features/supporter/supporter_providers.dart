import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock.dart';
import '../account/account_providers.dart';
import '../settings/reader_settings.dart';
import 'billing_port.dart';
import 'revenuecat_billing.dart';
import 'supporter.dart';

const _androidKey = String.fromEnvironment('REVENUECAT_ANDROID_KEY');
const _iosKey = String.fromEnvironment('REVENUECAT_IOS_KEY');

/// Cada loja tem a sua chave do RevenueCat (Play: goog_..., Apple: appl_...).
String revenueCatKeyFor(
  TargetPlatform platform, {
  required String android,
  required String ios,
}) => platform == TargetPlatform.iOS ? ios : android;
const _debugSupporter = bool.fromEnvironment('SUPPORTER_DEBUG');

/// A loja: RevenueCat se o app foi montado com a chave; senão, "sem loja".
final billingProvider = Provider<BillingPort>((ref) {
  if (_debugSupporter && !kReleaseMode) return const DebugSupporterBilling();
  final key = revenueCatKeyFor(
    defaultTargetPlatform,
    android: _androidKey,
    ios: _iosKey,
  );
  if (key.isEmpty) return const NoStoreBilling();
  return RevenueCatBilling(key);
});

const _cacheKey = 'supporter.cache';

/// Situação do Apoiador. Começa pela cópia guardada no aparelho (funciona
/// sem internet) e se atualiza com a loja.
class SupporterNotifier extends Notifier<Supporter> {
  BillingPort get _billing => ref.read(billingProvider);

  @override
  Supporter build() {
    final sub = ref
        .watch(billingProvider)
        .changes
        .listen(_set, onError: (Object e) => debugPrint('Apoiador: $e'));
    ref.onDispose(sub.cancel);
    unawaited(refresh());
    return _readCache();
  }

  Supporter _readCache() {
    final raw = ref.read(sharedPreferencesProvider).getString(_cacheKey);
    if (raw == null) return Supporter.none;
    try {
      return Supporter.fromJson((jsonDecode(raw) as Map).cast());
    } catch (_) {
      return Supporter.none;
    }
  }

  void _set(Supporter s) {
    if (!ref.mounted) return;
    state = s;
    ref
        .read(sharedPreferencesProvider)
        .setString(_cacheKey, jsonEncode(s.toJson()));
  }

  /// Pergunta à loja. Sem resposta, fica com a cópia guardada.
  Future<void> refresh() async {
    try {
      _set(await _billing.status());
    } catch (e) {
      debugPrint('Apoiador (sem resposta da loja): $e');
    }
  }

  Future<PurchaseOutcome> buy(SupporterPlan plan) async {
    final out = await _billing.buy(plan);
    if (out == PurchaseOutcome.success) await refresh();
    if (out == PurchaseOutcome.alreadyOwned) {
      // A conta já comprou (ex.: reinstalou): restaura em vez de falhar.
      return await restore() == RestoreOutcome.restored
          ? PurchaseOutcome.success
          : PurchaseOutcome.failed;
    }
    return out;
  }

  /// Restaura a compra feita com a mesma conta Google.
  Future<RestoreOutcome> restore() async {
    try {
      _set(await _billing.restore());
    } catch (e) {
      debugPrint('Apoiador (restaurar): $e');
      return RestoreOutcome.unavailable;
    }
    return isSupporter(state, ref.read(clockProvider).now())
        ? RestoreOutcome.restored
        : RestoreOutcome.none;
  }
}

final supporterProvider = NotifierProvider<SupporterNotifier, Supporter>(
  SupporterNotifier.new,
);

/// Se os extras estão abertos agora.
final isSupporterProvider = Provider<bool>(
  (ref) =>
      ref.watch(reviewAccessProvider) ||
      isSupporter(ref.watch(supporterProvider), ref.watch(clockProvider).now()),
);
