import 'dart:async';

/// Quando sincronizar: [now] (ao abrir, ao ir para o segundo plano, ao
/// entrar) e [changed] (cada mudança no banco; espera [delay] sem mudanças
/// novas, para juntar várias numa sincronização só).
class SyncScheduler {
  SyncScheduler(this._run, {this.delay = const Duration(seconds: 3)});

  final Future<void> Function() _run;
  final Duration delay;
  Timer? _timer;

  void changed() {
    _timer?.cancel();
    _timer = Timer(delay, () => unawaited(_run()));
  }

  void now() {
    _timer?.cancel();
    unawaited(_run());
  }

  void dispose() => _timer?.cancel();
}
