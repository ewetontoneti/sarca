import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/reader_settings.dart';
import '../account/protect_progress_card.dart';

/// Preferência: a pessoa já passou pelas boas-vindas da 1ª abertura.
const kWelcomeDoneKey = 'welcome.done';

/// Se as boas-vindas já foram vistas (ou puladas).
///
/// Quem atualiza da 1.0.0 não tem a preferência, mas já abriu o app antes
/// (`app.sessions` > 0): conta como visto. Na instalação nova grava `false`
/// logo na 1ª leitura, antes de a contagem de aberturas subir, para que
/// fechar o app no meio das boas-vindas as mostre de novo.
class WelcomeDoneNotifier extends Notifier<bool> {
  @override
  bool build() {
    final prefs = ref.read(sharedPreferencesProvider);
    final saved = prefs.getBool(kWelcomeDoneKey);
    if (saved != null) return saved;
    final returning = (prefs.getInt(SessionCount.key) ?? 0) > 0;
    prefs.setBool(kWelcomeDoneKey, returning);
    return returning;
  }

  void finish() {
    state = true;
    ref.read(sharedPreferencesProvider).setBool(kWelcomeDoneKey, true);
  }
}

final welcomeDoneProvider = NotifierProvider<WelcomeDoneNotifier, bool>(
  WelcomeDoneNotifier.new,
);
