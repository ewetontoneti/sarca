import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/router.dart';
import 'package:sarca/features/supporter/supporter.dart';
import 'package:sarca/features/supporter/supporter_providers.dart';

import '../../helpers/fake_billing.dart';
import '../../helpers/fixed_clock.dart';
import '../../helpers/user_app.dart';

ProviderContainer containerOf(WidgetTester t) =>
    ProviderScope.containerOf(t.element(find.byType(Scaffold).first));

Future<void> openSupporter(WidgetTester t, {String? extra}) async {
  containerOf(t)
      .read(routerProvider)
      .push(extra == null ? '/apoiador' : '/apoiador?extra=$extra');
  await t.pumpAndSettle();
}

Future<void> scrollTo(WidgetTester t, Finder f) =>
    t.scrollUntilVisible(f, 300, scrollable: find.byType(Scrollable).last);

void main() {
  testWidgets('mostra os 6 extras, 3 preços e restaurar', (t) async {
    await pumpUserApp(t, billing: FakeBilling());
    await openSupporter(t);
    for (final title in [
      'Manhã e Noite com Spurgeon',
      'Estudo do versículo',
      'Planos por tema',
      'Diário de oração',
      'Imagens e widget premium',
      'Cores do app e selo',
    ]) {
      await scrollTo(t, find.text(title));
      expect(find.text(title), findsOneWidget);
    }
    expect(
      find.text('Você ajuda a manter o app sem propaganda.'),
      findsOneWidget,
    );
    for (final price in [r'R$ 4,99', r'R$ 24,90', r'R$ 49,90']) {
      await scrollTo(t, find.textContaining(price));
      expect(find.textContaining(price), findsOneWidget);
    }
    // "7 dias grátis" no mensal e no anual, não no vitalício.
    expect(find.text('7 dias grátis'), findsNWidgets(2));
    await scrollTo(t, find.text('Restaurar compra'));
    expect(find.text('Restaurar compra'), findsOneWidget);
    await scrollTo(
      t,
      find.text('Cancele quando quiser na Play Store, em Assinaturas.'),
    );
  });

  testWidgets('anual vem destacado e selecionado', (t) async {
    await pumpUserApp(t, billing: FakeBilling());
    await openSupporter(t);
    await scrollTo(t, find.text('Melhor preço'));
    final annual = find.ancestor(
      of: find.text('Melhor preço'),
      matching: find.byKey(const ValueKey('offer-annual')),
    );
    expect(annual, findsOneWidget);
    final selected = t.widget<RadioGroup<SupporterPlan>>(
      find.byType(RadioGroup<SupporterPlan>),
    );
    expect(selected.groupValue, SupporterPlan.annual);
  });

  testWidgets('extra tocado aparece primeiro', (t) async {
    await pumpUserApp(t, billing: FakeBilling());
    await openSupporter(t, extra: 'prayerJournal');
    final journal = t.getTopLeft(find.text('Diário de oração')).dy;
    await scrollTo(t, find.text('Manhã e Noite com Spurgeon'));
    final spurgeon = t.getTopLeft(find.text('Manhã e Noite com Spurgeon')).dy;
    expect(journal, lessThan(spurgeon));
  });

  testWidgets('desistir não mostra erro', (t) async {
    final billing = FakeBilling(nextOutcome: PurchaseOutcome.cancelled);
    await pumpUserApp(t, billing: billing);
    await openSupporter(t);
    await scrollTo(t, find.text('Assinar'));
    await t.tap(find.text('Assinar'));
    await t.pumpAndSettle();
    expect(billing.bought, [SupporterPlan.annual]);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Assinar'), findsOneWidget);
  });

  testWidgets('pagamento pendente avisa', (t) async {
    await pumpUserApp(
      t,
      billing: FakeBilling(nextOutcome: PurchaseOutcome.pending),
    );
    await openSupporter(t);
    await scrollTo(t, find.text('Assinar'));
    await t.tap(find.text('Assinar'));
    await t.pump();
    expect(
      find.text(
        'Pagamento em processamento. Os extras abrem quando a loja confirmar.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('loja indisponível: aviso e restaurar continua', (t) async {
    final billing = FakeBilling(offersList: const []);
    await pumpUserApp(t, billing: billing);
    await openSupporter(t);
    await scrollTo(
      t,
      find.text(
        'Não foi possível falar com a loja agora. Verifique a internet e tente de novo.',
      ),
    );
    expect(find.text('Assinar'), findsNothing);
    await scrollTo(t, find.text('Restaurar compra'));
    await t.tap(find.text('Restaurar compra'));
    await t.pump();
    expect(billing.restoreCalls, 1);
    expect(
      find.text('Nenhuma compra encontrada nesta conta Google.'),
      findsOneWidget,
    );
  });

  testWidgets('restaurar sem resposta da loja não diz "nenhuma compra"', (
    t,
  ) async {
    final billing = FakeBilling()..throwOnRestore = true;
    await pumpUserApp(t, billing: billing);
    await openSupporter(t);
    await scrollTo(t, find.text('Restaurar compra'));
    await t.tap(find.text('Restaurar compra'));
    await t.pump();
    expect(
      find.text(
        'Não foi possível falar com a loja agora. Verifique a internet e tente de novo.',
      ),
      findsWidgets,
    );
    expect(
      find.text('Nenhuma compra encontrada nesta conta Google.'),
      findsNothing,
    );
  });

  testWidgets('compra concluída fecha a tela e agradece', (t) async {
    await pumpUserApp(t, billing: FakeBilling());
    await openSupporter(t);
    await scrollTo(t, find.text('Assinar'));
    await t.tap(find.text('Assinar'));
    await t.pumpAndSettle();
    expect(find.text('Assinar'), findsNothing);
    expect(find.text('Obrigado por apoiar o Sarça!'), findsOneWidget);
    expect(containerOf(t).read(isSupporterProvider), isTrue);
  });

  group('convite semanal na Hoje', () {
    final invite = find.text('Conheça o Apoiador');
    // Instalado há 10 dias.
    final installed = kTestNow.subtract(const Duration(days: 10));
    final prefs = {'offer.firstSeenAt': installed.millisecondsSinceEpoch};

    testWidgets('aparece depois da 1ª semana e "Agora não" esconde', (t) async {
      await pumpUserApp(t, billing: FakeBilling(), prefs: prefs);
      await scrollTo(t, invite);
      expect(invite, findsOneWidget);
      await t.tap(
        find.descendant(
          of: find.byKey(const ValueKey('supporter-invite')),
          matching: find.text('Agora não'),
        ),
      );
      await t.pumpAndSettle();
      expect(invite, findsNothing);
    });

    testWidgets('nunca na 1ª semana de uso', (t) async {
      await pumpUserApp(t, billing: FakeBilling());
      expect(
        find.text('Conheça o Apoiador', skipOffstage: false),
        findsNothing,
      );
    });

    testWidgets('nunca para Apoiador', (t) async {
      await pumpUserApp(
        t,
        prefs: prefs,
        billing: FakeBilling(
          current: Supporter(active: true, expiresAt: DateTime.utc(2099)),
        ),
      );
      expect(
        find.text('Conheça o Apoiador', skipOffstage: false),
        findsNothing,
      );
    });

    testWidgets('não volta antes de 7 dias', (t) async {
      final shown = kTestNow.subtract(const Duration(days: 6));
      await pumpUserApp(
        t,
        billing: FakeBilling(),
        clock: FixedClock(kTestNow),
        prefs: {...prefs, 'offer.lastShownAt': shown.millisecondsSinceEpoch},
      );
      expect(
        find.text('Conheça o Apoiador', skipOffstage: false),
        findsNothing,
      );
    });
  });
}
