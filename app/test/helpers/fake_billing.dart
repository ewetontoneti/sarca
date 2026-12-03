import 'dart:async';

import 'package:sarca/features/supporter/billing_port.dart';
import 'package:sarca/features/supporter/supporter.dart';

/// Loja falsa: o teste decide o estado, as ofertas e o resultado da compra.
class FakeBilling implements BillingPort {
  FakeBilling({
    this.current = Supporter.none,
    List<SupporterOffer>? offersList,
    this.nextOutcome = PurchaseOutcome.success,
    this.afterPurchase,
  }) : offersList = offersList ?? defaultOffers;

  static const defaultOffers = [
    SupporterOffer(
      plan: SupporterPlan.monthly,
      price: r'R$ 4,99',
      hasTrial: true,
    ),
    SupporterOffer(
      plan: SupporterPlan.annual,
      price: r'R$ 24,90',
      hasTrial: true,
    ),
    SupporterOffer(
      plan: SupporterPlan.lifetime,
      price: r'R$ 49,90',
      hasTrial: false,
    ),
  ];

  /// Estado que a loja devolve.
  Supporter current;
  List<SupporterOffer> offersList;
  PurchaseOutcome nextOutcome;

  /// Estado depois de uma compra bem-sucedida (padrão: anual ativo).
  Supporter? afterPurchase;
  bool throwOnStatus = false;

  /// Simula a loja sem responder ao "Restaurar" (sem internet).
  bool throwOnRestore = false;

  /// O que "Restaurar" encontra (padrão: o estado atual).
  Supporter? restored;
  int restoreCalls = 0;
  final bought = <SupporterPlan>[];
  final _changes = StreamController<Supporter>.broadcast();

  /// Simula a loja avisando uma mudança (ex.: assinatura venceu).
  void emit(Supporter s) {
    current = s;
    _changes.add(s);
  }

  @override
  Stream<Supporter> get changes => _changes.stream;

  @override
  Future<Supporter> status() async {
    if (throwOnStatus) throw Exception('sem internet');
    return current;
  }

  @override
  Future<List<SupporterOffer>> offers() async => offersList;

  @override
  Future<PurchaseOutcome> buy(SupporterPlan plan) async {
    bought.add(plan);
    if (nextOutcome == PurchaseOutcome.success) {
      current =
          afterPurchase ??
          Supporter(
            active: true,
            expiresAt: DateTime.utc(2099),
            willRenew: true,
          );
    }
    return nextOutcome;
  }

  @override
  Future<Supporter> restore() async {
    restoreCalls++;
    if (throwOnRestore) throw Exception('sem internet');
    return current = restored ?? current;
  }
}
