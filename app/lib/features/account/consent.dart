import 'package:shared_preferences/shared_preferences.dart';

import '../../core/clock.dart';

/// Versão do texto da tela de consentimento (LGPD). Mudou o que sobe para a
/// nuvem? Sobe a versão e a pessoa concorda de novo.
const kConsentVersion = 1;

bool hasConsent(SharedPreferences prefs) =>
    (prefs.getInt('consent.version') ?? 0) >= kConsentVersion;

/// Grava no aparelho; a sincronização leva o registro para a nuvem.
Future<void> recordConsent(SharedPreferences prefs, Clock clock) async {
  await prefs.setInt('consent.version', kConsentVersion);
  await prefs.setString('consent.at', clock.now().toUtc().toIso8601String());
}
