import 'supporter.dart';

/// Porta da loja (Google Play via RevenueCat). Trocada por uma falsa nos
/// testes e pela [NoStoreBilling] quando o app não tem a chave da loja.
abstract class BillingPort {
  Future<Supporter> status();

  /// Mudanças avisadas pela loja (compra, renovação, vencimento).
  Stream<Supporter> get changes;

  /// Preços da loja; vazio quando a loja não responde.
  Future<List<SupporterOffer>> offers();
  Future<PurchaseOutcome> buy(SupporterPlan plan);

  /// Restaura a compra da conta. Lança [StoreUnavailable] (ou outro erro)
  /// quando a loja não responde.
  Future<Supporter> restore();
}

/// A loja não respondeu (sem internet, sem Google Play ou sem a chave).
class StoreUnavailable implements Exception {
  const StoreUnavailable();
  @override
  String toString() => 'StoreUnavailable';
}

/// Sem loja: nunca trava, só diz que não há o que comprar.
class NoStoreBilling implements BillingPort {
  const NoStoreBilling();

  @override
  Future<Supporter> status() async => Supporter.none;

  @override
  Stream<Supporter> get changes => const Stream.empty();

  @override
  Future<List<SupporterOffer>> offers() async => const [];

  @override
  Future<PurchaseOutcome> buy(SupporterPlan plan) async =>
      PurchaseOutcome.unavailable;

  @override
  Future<Supporter> restore() async => throw const StoreUnavailable();
}

/// Só em modo debug (`--dart-define=SUPPORTER_DEBUG=true`): finge um
/// Apoiador anual ativo, para testar os extras no celular sem a loja.
class DebugSupporterBilling extends NoStoreBilling {
  const DebugSupporterBilling();

  static final _active = Supporter(
    active: true,
    willRenew: true,
    expiresAt: DateTime.utc(2099),
  );

  @override
  Future<Supporter> status() async => _active;

  @override
  Future<Supporter> restore() async => _active;
}
