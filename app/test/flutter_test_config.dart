import 'dart:async';

import 'package:timezone/data/latest.dart' as tzdata;

/// Roda antes de todos os testes: carrega os fusos horários (o app faz isso
/// no main) para o agendamento das notificações funcionar em qualquer teste.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  tzdata.initializeTimeZones();
  await testMain();
}
