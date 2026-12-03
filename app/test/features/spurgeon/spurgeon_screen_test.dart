import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/router.dart';
import 'package:sarca/features/supporter/supporter.dart';

import '../../helpers/fake_billing.dart';
import '../../helpers/fixed_clock.dart';
import '../../helpers/user_app.dart';

final card = find.text('Manhã e Noite com Spurgeon');

FakeBilling supporter() => FakeBilling(
  current: Supporter(active: true, expiresAt: DateTime.utc(2099)),
);

Future<void> scrollToCard(WidgetTester t) async {
  await t.scrollUntilVisible(
    card,
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await t.pumpAndSettle();
}

ProviderContainer containerOf(WidgetTester t) =>
    ProviderScope.containerOf(t.element(find.byType(Scaffold).first));

void main() {
  testWidgets('sem Apoiador: cartão com cadeado abre a oferta', (t) async {
    await pumpUserApp(t, billing: FakeBilling());
    await scrollToCard(t);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('spurgeon-card')),
        matching: find.byIcon(Icons.lock_outline),
      ),
      findsOneWidget,
    );
    await t.tap(card);
    await t.pumpAndSettle();
    expect(find.text('Seja Apoiador'), findsOneWidget);
    // O extra tocado vem primeiro na lista.
    expect(find.text('Manhã e Noite com Spurgeon'), findsOneWidget);
  });

  testWidgets('Apoiador de manhã: abre na Manhã com versículo e notas', (
    t,
  ) async {
    // 1º/12/2026 às 10h.
    await pumpUserApp(t, billing: supporter());
    await scrollToCard(t);
    await t.tap(card);
    await t.pumpAndSettle();
    expect(DefaultTabController.of(t.element(find.byType(TabBar))).index, 0);
    expect(find.text('Manhã'), findsOneWidget);
    expect(find.text('Noite'), findsOneWidget);
    final report = find.textContaining('Reportar erro');
    await t.dragUntilVisible(
      report,
      find.byType(ListView).first,
      const Offset(0, -300),
    );
    expect(report, findsWidgets);
  });

  testWidgets('às 18h abre na Noite', (t) async {
    await pumpUserApp(
      t,
      billing: supporter(),
      clock: FixedClock(DateTime(2026, 12, 1, 18)),
    );
    await scrollToCard(t);
    await t.tap(card);
    await t.pumpAndSettle();
    expect(DefaultTabController.of(t.element(find.byType(TabBar))).index, 1);
  });

  testWidgets('leitura de 1º de janeiro: versículo, corpo e notas', (t) async {
    await pumpUserApp(
      t,
      billing: supporter(),
      clock: FixedClock(DateTime(2027, 1, 1, 9)),
    );
    containerOf(t).read(routerProvider).go('/hoje/spurgeon');
    await t.pumpAndSettle();
    expect(
      find.textContaining('comeram dos frutos da terra de Canaã'),
      findsOneWidget,
    );
    expect(find.textContaining('Josué 5:12'), findsOneWidget);
    await t.scrollUntilVisible(
      find.text('Notas'),
      400,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Notas'), findsOneWidget);
  });

  testWidgets('tela presa ao dia da abertura', (t) async {
    final clock = FixedClock(DateTime(2026, 12, 31, 23, 59));
    await pumpUserApp(t, billing: supporter(), clock: clock);
    containerOf(t).read(routerProvider).go('/hoje/spurgeon');
    await t.pumpAndSettle();
    expect(find.textContaining('31 de dezembro'), findsOneWidget);
    clock.value = DateTime(2027, 1, 1, 0, 1);
    await t.pumpAndSettle();
    expect(find.textContaining('31 de dezembro'), findsOneWidget);
  });

  testWidgets('assinatura vencida: rota direta volta à oferta', (t) async {
    await pumpUserApp(t, billing: FakeBilling());
    containerOf(t).read(routerProvider).go('/hoje/spurgeon');
    await t.pumpAndSettle();
    expect(find.text('Seja Apoiador'), findsOneWidget);
  });
}
