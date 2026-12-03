import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/features/plans/plan_day_screen.dart';
import 'package:sarca/features/plans/plans_screen.dart';

import '../../helpers/fake_review.dart';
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

  testWidgets('desfazer o dia pede confirmação', (t) async {
    await openPlans(t);
    await startPsalms(t);
    await tapAndFlush(t, find.text('Ler o dia 1'));
    await t.scrollUntilVisible(find.text('Concluí o dia 1'), 200);
    await tapAndFlush(t, find.text('Concluí o dia 1'));
    await t.tap(find.text('Dia concluído'));
    await t.pumpAndSettle();
    expect(find.text('Desfazer este dia?'), findsOneWidget);
    await t.tap(find.text('Cancelar'));
    await t.pumpAndSettle();
    expect(find.text('Dia concluído'), findsOneWidget);
    await t.tap(find.text('Dia concluído'));
    await t.pumpAndSettle();
    await tapAndFlush(t, find.text('Desfazer'));
    expect(find.text('Concluí o dia 1'), findsOneWidget);
  });

  testWidgets('concluir o último dia mostra "Plano concluído! 🎉" e pede a '
      'avaliação uma vez', (t) async {
    final review = FakeReview();
    await pumpUserApp(
      t,
      review: review,
      clock: FixedClock(hoje),
      repo: FakeBibleRepository(versesPerChapter: 40),
      seed: (repo) async {
        final e = await repo.startPlan('psalmsProverbs31', '2026-11-25');
        for (var d = 1; d <= 30; d++) {
          await repo.setPlanDayDone(e, d, true);
        }
      },
    );
    await t.tap(find.text('Planos'));
    await t.pumpAndSettle();
    await t.tap(find.text('Salmos e Provérbios em 31 dias'));
    await t.pumpAndSettle();
    await tapAndFlush(t, find.text('Ler o dia 31'));
    // Aciona o botão direto: a lista de 6 passagens o deixa rente à barra
    // de baixo na tela de teste, e o toque cairia em outro elemento.
    t
        .widget<FilledButton>(
          find.ancestor(
            of: find.text('Concluí o dia 31'),
            matching: find.byType(FilledButton),
          ),
        )
        .onPressed!();
    for (var i = 0; i < 5; i++) {
      await t.runAsync(() => Future<void>.delayed(Duration.zero));
      await t.pump(const Duration(milliseconds: 20));
    }
    // A conquista nova aparece primeiro; o aviso do plano vem na fila.
    expect(find.text('Conquista: Primeiro capítulo'), findsOneWidget);
    // Deixa o banco responder se o plano terminou.
    for (var i = 0; i < 5; i++) {
      await t.runAsync(() => Future<void>.delayed(Duration.zero));
      await t.pump(const Duration(milliseconds: 20));
    }
    // Pode haver mais de uma conquista na fila (4 s cada).
    final seen = <String>{};
    for (
      var i = 0;
      i < 8 && find.text('Plano concluído! 🎉').evaluate().isEmpty;
      i++
    ) {
      for (final e
          in find
              .descendant(
                of: find.byType(SnackBar),
                matching: find.byType(Text),
              )
              .evaluate()) {
        seen.add((e.widget as Text).data ?? '');
      }
      await t.pump(const Duration(seconds: 2));
      await t.pumpAndSettle();
    }
    expect(
      find.text('Plano concluído! 🎉'),
      findsOneWidget,
      reason: 'avisos vistos: $seen',
    );
    expect(review.requests, 1);
  });

  testWidgets(
    'lista de dias anuncia "lido" no TalkBack e Sair do plano tem 56',
    (t) async {
      await openPlans(t);
      await startPsalms(t);
      await tapAndFlush(t, find.text('Ler o dia 1'));
      await t.scrollUntilVisible(find.text('Concluí o dia 1'), 200);
      await tapAndFlush(t, find.text('Concluí o dia 1'));
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              (w.properties.label ?? '').startsWith('Dia 1, lido'),
        ),
        findsOneWidget,
      );
      await t.scrollUntilVisible(find.text('Sair do plano'), 400);
      expect(
        t.getSize(find.widgetWithText(TextButton, 'Sair do plano')).height,
        greaterThanOrEqualTo(56),
      );
    },
  );
}
