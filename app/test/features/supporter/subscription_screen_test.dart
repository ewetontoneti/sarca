import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/router.dart';
import 'package:sarca/features/supporter/supporter.dart';

import '../../helpers/fake_billing.dart';
import '../../helpers/user_app.dart';

ProviderContainer containerOf(WidgetTester t) =>
    ProviderScope.containerOf(t.element(find.byType(Scaffold).first));

Future<void> go(WidgetTester t, String route) async {
  containerOf(t).read(routerProvider).go(route);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('sem Apoiador: convite e restaurar', (t) async {
    final billing = FakeBilling();
    await pumpUserApp(t, billing: billing);
    await go(t, '/eu/assinatura');
    expect(find.text('Você ainda não é Apoiador'), findsOneWidget);
    expect(find.text('Gerenciar ou cancelar'), findsNothing);
    await t.tap(find.text('Restaurar compra'));
    await t.pumpAndSettle();
    expect(billing.restoreCalls, 1);
    expect(
      find.text('Nenhuma compra encontrada nesta conta Google.'),
      findsOneWidget,
    );
    // Sem resposta da loja, diz isso (e não "nenhuma compra").
    billing.throwOnRestore = true;
    ScaffoldMessenger.of(
      t.element(find.byType(Scaffold).last),
    ).hideCurrentSnackBar();
    await t.pumpAndSettle();
    await t.tap(find.text('Restaurar compra'));
    await t.pumpAndSettle();
    expect(
      find.text(
        'Não foi possível falar com a loja agora. Verifique a internet e tente de novo.',
      ),
      findsOneWidget,
    );
    await t.tap(find.text('Conhecer o Apoiador'));
    await t.pumpAndSettle();
    expect(find.text('Seja Apoiador'), findsOneWidget);
  });

  testWidgets('anual ativo: renovação e gerenciar na Play', (t) async {
    final opened = <Uri>[];
    await pumpUserApp(
      t,
      launcher: (u) async {
        opened.add(u);
        return true;
      },
      billing: FakeBilling(
        current: Supporter(
          active: true,
          willRenew: true,
          expiresAt: DateTime(2027, 3, 12, 12).toUtc(),
        ),
      ),
    );
    await go(t, '/eu/assinatura');
    expect(find.text('Apoiador ativo · renova em 12/03/2027'), findsOneWidget);
    await t.tap(find.text('Gerenciar ou cancelar'));
    await t.pumpAndSettle();
    expect(
      opened.single.toString(),
      'https://play.google.com/store/account/subscriptions?package=app.sarca.biblia',
    );
  });

  testWidgets('cancelado: mostra até quando vale', (t) async {
    await pumpUserApp(
      t,
      billing: FakeBilling(
        current: Supporter(
          active: true,
          expiresAt: DateTime(2027, 3, 12, 12).toUtc(),
          manageUrl: Uri.parse('https://play.google.com/x'),
        ),
      ),
    );
    await go(t, '/eu/assinatura');
    expect(
      find.text('Apoiador ativo · termina em 12/03/2027, sem renovar'),
      findsOneWidget,
    );
  });

  testWidgets('vitalício: agradece e não tem cancelar', (t) async {
    await pumpUserApp(
      t,
      billing: FakeBilling(
        current: const Supporter(active: true, lifetime: true),
      ),
    );
    await go(t, '/eu/assinatura');
    expect(find.text('Apoiador vitalício · obrigado!'), findsOneWidget);
    expect(find.text('Gerenciar ou cancelar'), findsNothing);
  });

  testWidgets('em teste: mostra o fim do teste', (t) async {
    await pumpUserApp(
      t,
      billing: FakeBilling(
        current: Supporter(
          active: true,
          inTrial: true,
          willRenew: true,
          expiresAt: DateTime(2026, 12, 5, 12).toUtc(),
        ),
      ),
    );
    await go(t, '/eu/assinatura');
    expect(find.text('Teste grátis · termina em 05/12/2026'), findsOneWidget);
  });

  testWidgets('selo de Apoiador na aba Eu só para quem apoia', (t) async {
    await pumpUserApp(
      t,
      billing: FakeBilling(
        current: Supporter(active: true, expiresAt: DateTime.utc(2099)),
      ),
    );
    await go(t, '/eu');
    expect(find.widgetWithText(Chip, 'Apoiador'), findsOneWidget);
  });

  testWidgets('sem selo para quem não apoia; item Assinatura existe', (
    t,
  ) async {
    await pumpUserApp(t, billing: FakeBilling());
    await go(t, '/eu');
    expect(find.widgetWithText(Chip, 'Apoiador'), findsNothing);
    await t.ensureVisible(find.text('Assinatura', skipOffstage: false));
    await t.pumpAndSettle();
    expect(find.text('Assinatura'), findsOneWidget);
  });
}
