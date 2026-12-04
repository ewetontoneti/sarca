import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/crash_reporter.dart';

class FakeCrashReporter implements CrashReporter {
  final records = <(Object, bool)>[];

  @override
  Future<void> record(Object error, StackTrace? stack, {bool fatal = false}) async {
    records.add((error, fatal));
  }
}

void main() {
  late FlutterExceptionHandler? oldFlutter;
  late ErrorCallback? oldPlatform;

  setUp(() {
    oldFlutter = FlutterError.onError;
    oldPlatform = PlatformDispatcher.instance.onError;
  });
  tearDown(() {
    FlutterError.onError = oldFlutter;
    PlatformDispatcher.instance.onError = oldPlatform;
  });

  test('erro de tela chega ao relatório como não fatal', () {
    final r = FakeCrashReporter();
    installErrorHandlers(r);
    FlutterError.onError!(FlutterErrorDetails(exception: StateError('tela')));
    expect(r.records.single.$1, isA<StateError>());
    expect(r.records.single.$2, isFalse);
  });

  test('erro solto chega como fatal e é dado como tratado', () {
    final r = FakeCrashReporter();
    installErrorHandlers(r);
    final handled = PlatformDispatcher.instance.onError!(
      StateError('solto'),
      StackTrace.current,
    );
    expect(handled, isTrue);
    expect(r.records.single.$2, isTrue);
  });

  test('sem Firebase, o relatório vazio não faz nada nem quebra', () async {
    await const NoCrashReporter().record(StateError('x'), null, fatal: true);
  });
}
