import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/features/plans/plan_day_screen.dart';
import 'package:sarca/features/plans/plans_screen.dart';

import '../../helpers/fake_bible_repository.dart';
import '../../helpers/fixed_clock.dart';
import '../../helpers/user_app.dart';

final hoje = DateTime(2026, 12, 25, 9);

Future<void> openPlans(WidgetTester t) async {
  await pumpUserApp(
    t,
    clock: FixedClock(hoje),
    repo: FakeBibleRepository(versesPerChapter: 40),
  );
  await t.tap(find.text('Planos'));
  await t.pumpAndSettle();
}

Future<void> startPsalms(WidgetTester t) async {
  await t.tap(find.text('Salmos e Provérbios em 31 dias'));
  await t.pumpAndSettle();
  await tapAndFlush(t, find.text('Começar hoje'));
}

void main() {
  testWidgets('Planos lista os 4 planos com a duração', (t) async {
    await openPlans(t);
    expect(find.byType(PlansScreen), findsOneWidget);
    expect(find.text('Bíblia em 1 ano'), findsOneWidget);
    expect(find.text('Novo Testamento em 90 dias'), findsOneWidget);
    expect(find.text('Salmos e Provérbios em 31 dias'), findsOneWidget);
    expect(find.text('365 dias'), findsOneWidget);
    await t.scrollUntilVisible(find.text('Evangelhos em 30 dias'), 200);
    expect(find.text('30 dias'), findsOneWidget);
  });

  testWidgets('começar plano mostra "Dia 1 de 31" e as passagens', (t) async {
    await openPlans(t);
    await startPsalms(t);
    expect(find.textContaining('Dia 1 de 31'), findsOneWidget);
    await tapAndFlush(t, find.text('Ler o dia 1'));
    expect(find.byType(PlanDayScreen), findsOneWidget);
    expect(find.text('Salmos 1'), findsOneWidget);
    expect(find.text('Provérbios 1'), findsOneWidget);
  });

  testWidgets('concluir o dia marca capítulos e avança para o dia 2', (
    t,
  ) async {
    await openPlans(t);
    await startPsalms(t);
    await tapAndFlush(t, find.text('Ler o dia 1'));
    await t.scrollUntilVisible(find.text('Concluí o dia 1'), 200);
    await tapAndFlush(t, find.text('Concluí o dia 1'));
    expect(find.text('Dia concluído'), findsOneWidget);
    expect(find.text('Conquista: Primeiro capítulo'), findsOneWidget);
    // Cada passagem agora com ✓ (TalkBack: "lido").
    expect(find.byIcon(Icons.check_circle), findsWidgets);

    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.textContaining('Dia 2 de 31'), findsOneWidget);
  });

  testWidgets('passagem abre o leitor e a seta volta ao dia do plano', (
    t,
  ) async {
    await openPlans(t);
    await startPsalms(t);
    await tapAndFlush(t, find.text('Ler o dia 1'));
    await t.tap(find.text('Salmos 2'));
    await t.pumpAndSettle();
    expect(find.text('Salmos 2'), findsOneWidget); // título do leitor
    await t.tap(find.byTooltip('Voltar'));
    await t.pumpAndSettle();
    expect(find.byType(PlanDayScreen), findsOneWidget);
  });

  testWidgets('sair do plano pede confirmação e mantém os capítulos lidos', (
    t,
  ) async {
    final db = await pumpUserApp(
      t,
      clock: FixedClock(hoje),
      repo: FakeBibleRepository(versesPerChapter: 40),
    );
    await t.tap(find.text('Planos'));
    await t.pumpAndSettle();
    await startPsalms(t);
    await tapAndFlush(t, find.text('Ler o dia 1'));
    await t.scrollUntilVisible(find.text('Concluí o dia 1'), 200);
    await tapAndFlush(t, find.text('Concluí o dia 1'));
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();

    await t.scrollUntilVisible(find.text('Sair do plano'), 400);
    await t.tap(find.text('Sair do plano'));
    await t.pumpAndSettle();
    expect(find.text('Sair deste plano?'), findsOneWidget);
    await tapAndFlush(t, find.text('Sair do plano').last);
    expect(find.text('Começar hoje'), findsOneWidget);
    final reads = await db.select(db.chapterReads).get();
    expect(reads.where((r) => r.deletedAt == null), hasLength(5));
  });
}
