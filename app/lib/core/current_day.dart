import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'clock.dart';
import 'progress/day_key.dart';

/// O dia local de hoje ('AAAA-MM-DD'). Muda sozinho à meia-noite e quando o
/// app volta do segundo plano (o processo pode ficar vivo por dias), para a
/// sequência e o conteúdo do dia nunca ficarem presos em ontem.
class CurrentDayNotifier extends Notifier<String> {
  Timer? _timer;

  @override
  String build() {
    final clock = ref.watch(clockProvider);
    ref.onDispose(() => _timer?.cancel());
    _scheduleMidnight(clock);
    return dayKey(clock.now());
  }

  /// Confere a data de novo (ex.: ao voltar do segundo plano).
  void refresh() {
    final clock = ref.read(clockProvider);
    final today = dayKey(clock.now());
    if (today != state) state = today;
    _scheduleMidnight(clock);
  }

  void _scheduleMidnight(Clock clock) {
    _timer?.cancel();
    final now = clock.now();
    final next = DateTime(now.year, now.month, now.day + 1);
    _timer = Timer(next.difference(now) + const Duration(seconds: 1), refresh);
  }
}

final currentDayProvider = NotifierProvider<CurrentDayNotifier, String>(
  CurrentDayNotifier.new,
);
