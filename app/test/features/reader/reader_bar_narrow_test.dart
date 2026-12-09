import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_bible_repository.dart';
import '../../helpers/fixed_clock.dart';
import '../../helpers/user_app.dart';

// Barra do leitor em celular estreito (360 dp) lendo pelo plano: seta de
// voltar + 4 ícones + título, com as letras maiores da 1.0.1.
void main() {
  testWidgets('barra do leitor cabe em 360 dp lendo pelo plano', (t) async {
    t.view.physicalSize = const Size(360, 760);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await pumpUserApp(
      t,
      clock: FixedClock(DateTime(2026, 12, 25, 9)),
      repo: FakeBibleRepository(versesPerChapter: 40),
    );
    await t.tap(find.text('Planos'));
    await t.pumpAndSettle();
    await t.tap(find.text('Salmos e Provérbios em 31 dias'));
    await t.pumpAndSettle();
    await tapAndFlush(t, find.text('Começar hoje'));
    await tapAndFlush(t, find.text('Ler o dia 1'));
    await t.tap(find.text('Provérbios 1'));
    await t.pumpAndSettle();
    expect(find.byTooltip('Voltar'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
