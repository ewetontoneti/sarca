import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fixed_clock.dart';
import '../../helpers/user_app.dart';

void main() {
  testWidgets('com o app aberto, a sequência se atualiza na virada do dia', (
    t,
  ) async {
    final clock = FixedClock(DateTime(2026, 12, 1, 23, 59, 30));
    await pumpUserApp(
      t,
      clock: clock,
      seed: (r) => r.addActivity('2026-12-01', 'chapter'),
    );
    await t.tap(find.text('Eu'));
    await t.pumpAndSettle();
    expect(find.text('1 dia seguido'), findsOneWidget);

    // Três dias depois (dois sem leitura, e só há uma graça por semana).
    clock.value = DateTime(2026, 12, 4, 8);
    await t.pump(const Duration(seconds: 31));
    await t.pumpAndSettle();
    expect(find.text('Nenhum dia seguido'), findsOneWidget);
  });

  testWidgets('ao voltar do segundo plano, confere se o dia virou', (t) async {
    final clock = FixedClock(DateTime(2026, 12, 1, 10));
    await pumpUserApp(
      t,
      clock: clock,
      seed: (r) => r.addActivity('2026-12-01', 'chapter'),
    );
    await t.tap(find.text('Eu'));
    await t.pumpAndSettle();
    expect(find.text('1 dia seguido'), findsOneWidget);

    clock.value = DateTime(2026, 12, 4, 8);
    // Sequência real do Android: sair e voltar passa por todos os estados.
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    await t.pumpAndSettle();
    expect(find.text('Nenhum dia seguido'), findsOneWidget);
  });
}
