import 'package:sarca/core/clock.dart';

/// Relógio controlado pelo teste.
class FixedClock implements Clock {
  FixedClock(this.value);
  DateTime value;

  @override
  DateTime now() => value;
}
