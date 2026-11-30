import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Fonte do "agora" (hora local do aparelho). Substituível nos testes.
abstract class Clock {
  DateTime now();
}

class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}

final clockProvider = Provider<Clock>((ref) => const SystemClock());
