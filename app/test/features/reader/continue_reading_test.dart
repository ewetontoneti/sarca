import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_bible_repository.dart';
import '../../helpers/fixed_clock.dart';
import '../../helpers/user_app.dart';

// Defeito visto no iPhone (1.0.0): depois de ler um capítulo pelo plano, o
// cartão "Continuar leitura" da aba Hoje mostrava o capítulo antigo.
final hoje = DateTime(2026, 12, 25, 9);

Future<void> openApp(WidgetTester t) => pumpUserApp(
  t,
  clock: FixedClock(hoje),
  repo: FakeBibleRepository(versesPerChapter: 40),
  prefs: {'reader.lastBook': 40, 'reader.lastChapter': 1},
);

Future<void> tab(WidgetTester t, String name) async {
  await t.tap(find.text(name).last);
  await t.pumpAndSettle();
}

Future<void> readPsalm2FromPlan(WidgetTester t) async {
  await tab(t, 'Planos');
  await t.tap(find.text('Salmos e Provérbios em 31 dias'));
  await t.pumpAndSettle();
  await tapAndFlush(t, find.text('Começar hoje'));
  await tapAndFlush(t, find.text('Ler o dia 1'));
  await t.tap(find.text('Salmos 2'));
  await t.pumpAndSettle();
  expect(find.text('Salmos 2'), findsOneWidget); // título do leitor
}

Finder continueCard(String ref) => find.text('Continuar leitura: $ref');

Future<void> scrollToCard(WidgetTester t, String ref) async {
  await t.scrollUntilVisible(
    find.textContaining('Continuar leitura'),
    300,
    scrollable: find.byType(Scrollable).first,
  );
}

void main() {
  testWidgets('ler pelo plano com a Bíblia já aberta antes', (t) async {
    await openApp(t);
    await tab(t, 'Bíblia'); // leitor montado em Mateus 1
    await readPsalm2FromPlan(t);
    await t.tap(find.byTooltip('Voltar'));
    await t.pumpAndSettle();
    await tab(t, 'Hoje');
    await scrollToCard(t, 'Sl 2');
    expect(
      t.widget<Text>(find.textContaining('Continuar leitura')).data,
      'Continuar leitura: Salmos 2',
    );
  });

  testWidgets('ler pelo plano sem ter aberto a Bíblia', (t) async {
    await openApp(t);
    await readPsalm2FromPlan(t);
    await t.tap(find.byTooltip('Voltar'));
    await t.pumpAndSettle();
    await tab(t, 'Hoje');
    await scrollToCard(t, 'Sl 2');
    expect(
      t.widget<Text>(find.textContaining('Continuar leitura')).data,
      'Continuar leitura: Salmos 2',
    );
  });

  testWidgets('ler pelo plano e ir direto para Hoje pela barra', (t) async {
    await openApp(t);
    await tab(t, 'Bíblia');
    await readPsalm2FromPlan(t);
    await tab(t, 'Hoje');
    await scrollToCard(t, 'Sl 2');
    expect(
      t.widget<Text>(find.textContaining('Continuar leitura')).data,
      'Continuar leitura: Salmos 2',
    );
  });

  Future<void> openGospelsDay1(WidgetTester t) async {
    await tab(t, 'Planos');
    await t.scrollUntilVisible(find.text('Evangelhos em 30 dias'), 200);
    await t.tap(find.text('Evangelhos em 30 dias'));
    await t.pumpAndSettle();
    await tapAndFlush(t, find.text('Começar hoje'));
    await tapAndFlush(t, find.text('Ler o dia 1'));
  }

  Future<void> expectCard(WidgetTester t, String ref) async {
    await tab(t, 'Hoje');
    await scrollToCard(t, ref);
    expect(
      t.widget<Text>(find.textContaining('Continuar leitura')).data,
      'Continuar leitura: $ref',
    );
  }

  testWidgets('Evangelhos dia 1: Mateus 1, Mateus 2 e concluir o dia', (
    t,
  ) async {
    await openApp(t);
    await tab(t, 'Bíblia');
    await openGospelsDay1(t);
    for (final c in ['Mateus 1', 'Mateus 2']) {
      await t.tap(find.text(c));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Voltar'));
      await t.pumpAndSettle();
    }
    await t.scrollUntilVisible(find.text('Concluí o dia 1'), 200);
    await tapAndFlush(t, find.text('Concluí o dia 1'));
    await expectCard(t, 'Mateus 2');
  });

  testWidgets('Evangelhos dia 1: Mateus 1 e deslizar para Mateus 2', (
    t,
  ) async {
    await openApp(t);
    await openGospelsDay1(t);
    await t.tap(find.text('Mateus 1'));
    await t.pumpAndSettle();
    await t.fling(find.byType(PageView), const Offset(-400, 0), 1500);
    await t.pumpAndSettle();
    expect(find.text('Mateus 2'), findsOneWidget);
    await t.tap(find.byTooltip('Voltar'));
    await t.pumpAndSettle();
    await expectCard(t, 'Mateus 2');
  });
}
