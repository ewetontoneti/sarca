import 'package:sarca/features/worship/screen_awake.dart';

/// Registra as chamadas em vez de mexer na tela de verdade.
class FakeScreenAwake implements ScreenAwake {
  final calls = <String>[];

  @override
  Future<void> enable() async => calls.add('enable');

  @override
  Future<void> disable() async => calls.add('disable');
}
