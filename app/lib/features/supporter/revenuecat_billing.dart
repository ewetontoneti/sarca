import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import 'billing_port.dart';
import 'supporter.dart';

/// Direito configurado no RevenueCat.
const kEntitlementId = 'apoiador';

/// Loja real: Google Play via RevenueCat. Os pacotes da oferta atual são
/// `$rc_monthly`, `$rc_annual` e `$rc_lifetime`.
class RevenueCatBilling implements BillingPort {
  RevenueCatBilling(this._apiKey);
  final String _apiKey;

  Future<void>? _ready;
  final _changes = StreamController<Supporter>.broadcast();

  Future<void> _init() => _ready ??= () async {
    await Purchases.configure(PurchasesConfiguration(_apiKey));
    Purchases.addCustomerInfoUpdateListener(
      (info) => _changes.add(fromCustomerInfo(info)),
    );
  }();

  /// Converte a resposta da loja no estado do app.
  static Supporter fromCustomerInfo(CustomerInfo info) {
    final e = info.entitlements.active[kEntitlementId];
    if (e == null || !e.isActive) return Supporter.none;
    final exp = e.expirationDate == null
        ? null
        : DateTime.tryParse(e.expirationDate!);
    final url = info.managementURL;
    return Supporter(
      active: true,
      inTrial: e.periodType == PeriodType.trial,
      willRenew: e.willRenew,
      lifetime: e.expirationDate == null,
      expiresAt: exp?.toUtc(),
      manageUrl: url == null ? null : Uri.tryParse(url),
    );
  }

  @override
  Stream<Supporter> get changes async* {
    try {
      await _init();
    } catch (e) {
      debugPrint('RevenueCat: $e');
      return;
    }
    yield* _changes.stream;
  }

  @override
  Future<Supporter> status() async {
    await _init();
    return fromCustomerInfo(await Purchases.getCustomerInfo());
  }

  Future<Package?> _package(SupporterPlan plan) async {
    final current = (await Purchases.getOfferings()).current;
    if (current == null) return null;
    return switch (plan) {
      SupporterPlan.monthly => current.monthly,
      SupporterPlan.annual => current.annual,
      SupporterPlan.lifetime => current.lifetime,
    };
  }

  @override
  Future<List<SupporterOffer>> offers() async {
    try {
      await _init();
      final list = <SupporterOffer>[];
      for (final plan in SupporterPlan.values) {
        final p = await _package(plan);
        if (p == null) continue;
        final product = p.storeProduct;
        final hasTrial =
            product.defaultOption?.freePhase != null ||
            (product.subscriptionOptions ?? const []).any(
              (o) => o.freePhase != null,
            ) ||
            product.introductoryPrice?.price == 0;
        list.add(
          SupporterOffer(
            plan: plan,
            price: product.priceString,
            hasTrial: plan != SupporterPlan.lifetime && hasTrial,
          ),
        );
      }
      return list;
    } catch (e) {
      debugPrint('RevenueCat offers: $e');
      return const [];
    }
  }

  @override
  Future<PurchaseOutcome> buy(SupporterPlan plan) async {
    try {
      await _init();
      final p = await _package(plan);
      if (p == null) return PurchaseOutcome.unavailable;
      final result = await Purchases.purchase(PurchaseParams.package(p));
      final s = fromCustomerInfo(result.customerInfo);
      _changes.add(s);
      return s.active ? PurchaseOutcome.success : PurchaseOutcome.pending;
    } on PlatformException catch (e) {
      return switch (PurchasesErrorHelper.getErrorCode(e)) {
        PurchasesErrorCode.purchaseCancelledError => PurchaseOutcome.cancelled,
        PurchasesErrorCode.paymentPendingError => PurchaseOutcome.pending,
        PurchasesErrorCode.productAlreadyPurchasedError ||
        PurchasesErrorCode.receiptAlreadyInUseError =>
          PurchaseOutcome.alreadyOwned,
        PurchasesErrorCode.purchaseNotAllowedError ||
        PurchasesErrorCode.storeProblemError ||
        PurchasesErrorCode.networkError ||
        PurchasesErrorCode.configurationError ||
        PurchasesErrorCode.productNotAvailableForPurchaseError =>
          PurchaseOutcome.unavailable,
        _ => PurchaseOutcome.failed,
      };
    } catch (e) {
      debugPrint('RevenueCat buy: $e');
      return PurchaseOutcome.failed;
    }
  }

  @override
  Future<Supporter> restore() async {
    await _init();
    final s = fromCustomerInfo(await Purchases.restorePurchases());
    _changes.add(s);
    return s;
  }
}
