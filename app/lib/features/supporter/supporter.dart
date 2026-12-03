/// Os 3 jeitos de apoiar.
enum SupporterPlan { monthly, annual, lifetime }

/// Situação da assinatura "Apoiador", como a loja informou por último.
class Supporter {
  const Supporter({
    this.active = false,
    this.inTrial = false,
    this.willRenew = false,
    this.lifetime = false,
    this.expiresAt,
    this.manageUrl,
  });

  static const none = Supporter();

  final bool active;

  /// Está nos 7 dias grátis.
  final bool inTrial;

  /// Vai renovar sozinha (false depois de cancelar na Play).
  final bool willRenew;

  /// Compra única, sem vencimento.
  final bool lifetime;

  /// Vencimento (UTC). Null no vitalício.
  final DateTime? expiresAt;

  /// Página da loja para gerenciar ou cancelar.
  final Uri? manageUrl;

  Map<String, Object?> toJson() => {
    'active': active,
    'inTrial': inTrial,
    'willRenew': willRenew,
    'lifetime': lifetime,
    'expiresAt': expiresAt?.toUtc().toIso8601String(),
    'manageUrl': manageUrl?.toString(),
  };

  factory Supporter.fromJson(Map<String, Object?> j) {
    final exp = j['expiresAt'] as String?;
    final url = j['manageUrl'] as String?;
    return Supporter(
      active: j['active'] == true,
      inTrial: j['inTrial'] == true,
      willRenew: j['willRenew'] == true,
      lifetime: j['lifetime'] == true,
      expiresAt: exp == null ? null : DateTime.tryParse(exp),
      manageUrl: url == null ? null : Uri.tryParse(url),
    );
  }
}

/// Um preço oferecido pela loja.
class SupporterOffer {
  const SupporterOffer({
    required this.plan,
    required this.price,
    required this.hasTrial,
  });
  final SupporterPlan plan;

  /// Preço já formatado pela loja (ex.: "R$ 24,90").
  final String price;

  /// Tem os 7 dias grátis (só mensal e anual).
  final bool hasTrial;
}

/// Resultado da compra. [alreadyOwned]: a loja diz que esta conta já comprou
/// (ex.: app reinstalado); o app então restaura em vez de falhar.
enum PurchaseOutcome {
  success,
  cancelled,
  pending,
  failed,
  unavailable,
  alreadyOwned,
}

/// Resultado do "Restaurar compra": achou, não achou, ou a loja não
/// respondeu (sem internet / sem loja) — este nunca vira "não achou".
enum RestoreOutcome { restored, none, unavailable }

/// Se os extras estão abertos agora: ativo e (vitalício, sem vencimento
/// conhecido ou ainda antes do vencimento).
bool isSupporter(Supporter s, DateTime now) {
  if (!s.active) return false;
  if (s.lifetime) return true;
  final exp = s.expiresAt;
  return exp == null || exp.isAfter(now);
}
