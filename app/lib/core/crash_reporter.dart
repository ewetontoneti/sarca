import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Relatório de falhas (spec 8.4). Só leva dados técnicos do erro: nada de
/// nome, e-mail, anotações ou o que a pessoa leu.
abstract class CrashReporter {
  Future<void> record(Object error, StackTrace? stack, {bool fatal = false});
}

/// Envia ao Firebase Crashlytics (só na versão da loja).
class FirebaseCrashReporter implements CrashReporter {
  @override
  Future<void> record(Object error, StackTrace? stack, {bool fatal = false}) =>
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: fatal);
}

/// Sem Firebase (modo de teste, ou o Firebase não iniciou): não faz nada.
class NoCrashReporter implements CrashReporter {
  const NoCrashReporter();

  @override
  Future<void> record(
    Object error,
    StackTrace? stack, {
    bool fatal = false,
  }) async {}
}

final crashReporterProvider = Provider<CrashReporter>(
  (ref) => const NoCrashReporter(),
);

/// Liga os erros da tela e os erros soltos ao [reporter]. Os erros de tela
/// continuam aparecendo no console como antes.
void installErrorHandlers(CrashReporter reporter) {
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    previous?.call(details);
    reporter.record(details.exception, details.stack);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    reporter.record(error, stack, fatal: true);
    return true;
  };
}
