import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/data/user/user_data_repository.dart';
import 'package:sarca/data/user/user_database.dart';
import 'package:sarca/features/supporter/supporter.dart';

import '../../helpers/fake_bible_repository.dart';
import '../../helpers/fake_billing.dart';
import '../../helpers/fixed_clock.dart';
import '../../helpers/user_app.dart';

final hoje = DateTime(2026, 12, 25, 9);

FakeBilling supporter() => FakeBilling(
  current: Supporter(active: true, expiresAt: DateTime.utc(2099)),
);

Future<UserDatabase> open(
  WidgetTester t, {
  FakeBilling? billing,
  Future<void> Function(UserDataRepository)? seed,
  bool toPlans = true,
}) async {
  final db = await pumpUserApp(
    t,
    clock: FixedClock(hoje),
    repo: FakeBibleRepository(versesPerChapter: 40),
    billing: billing ?? supporter(),
    seed: seed,
  );
  if (toPlans) {
    await t.tap(find.text('Planos'));
    await t.pumpAndSettle();
  }
  return db;
}

Future<void> scrollTo(WidgetTester t, Finder f) async {
  await t.scrollUntilVisible(f, 300, scrollable: find.byType(Scrollable).last);
  await t.pumpAndSettle();
}

Future<void> openTopical(WidgetTester t, String title) async {
  await scrollTo(t, find.text(title));
  await tapAndFlush(t, find.text(title));
}

void main() {
  testWidgets('seção "Planos por tema" para todos, com cadeado', (t) async {
    await open(t, billing: FakeBilling());
    await scrollTo(t, find.text('Planos por tema'));
    await scrollTo(t, find.text('Ansiedade'));
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('topical-ansiedade')),
        matching: find.byIcon(Icons.lock_outline),
      ),
      findsOneWidget,
    );
    await scrollTo(t, find.text('O fruto do Espírito'));
    expect(find.text('O fruto do Espírito'), findsOneWidget);
  });

  testWidgets('sem Apoiador: tocar num tema abre a oferta', (t) async {
    await open(t, billing: FakeBilling());
    await openTopical(t, 'Ansiedade');
    expect(find.text('Seja Apoiador'), findsOneWidget);
  });

  testWidgets('planos básicos continuam sem portão', (t) async {
    await open(t, billing: FakeBilling());
    await tapAndFlush(t, find.text('Bíblia em 1 ano'));
    expect(find.text('Começar hoje'), findsOneWidget);
    expect(find.text('Seja Apoiador'), findsNothing);
  });

  testWidgets('Apoiador começa "Ansiedade": inscrição tema:ansiedade', (
    t,
  ) async {
    final db = await open(t);
    await openTopical(t, 'Ansiedade');
    expect(find.textContaining('A ansiedade aperta o peito'), findsOneWidget);
    expect(find.text('7 dias'), findsOneWidget);
    await tapAndFlush(t, find.text('Começar hoje'));
    final rows = await db.select(db.planEnrollments).get();
    expect(rows.single.planId, 'tema:ansiedade');
    expect(find.textContaining('Dia 1 de 7'), findsOneWidget);
  });

  testWidgets('dia mostra só o trecho, a frase e conclui', (t) async {
    await open(t, seed: (r) => r.startPlan('tema:ansiedade', '2026-12-25'));
    await openTopical(t, 'Ansiedade');
    await tapAndFlush(t, find.text('Ler o dia 1'));
    expect(find.text('Salmos 94:16-22'), findsOneWidget);
    expect(find.textContaining('Salmos 94:16 blivre'), findsOneWidget);
    expect(find.textContaining('Salmos 94:22 blivre'), findsOneWidget);
    expect(find.textContaining('Salmos 94:23 blivre'), findsNothing);
    await scrollTo(t, find.text('Salmos 131'));
    expect(find.text('Salmos 131'), findsOneWidget);
    await scrollTo(t, find.textContaining('Deus não se assusta'));
    expect(find.textContaining('Deus não se assusta'), findsOneWidget);
    await scrollTo(t, find.text('Concluí o dia 1'));
    await tapAndFlush(t, find.text('Concluí o dia 1'));
    expect(find.text('Dia concluído'), findsOneWidget);
  });

  testWidgets('último dia: "Plano concluído! 🎉"', (t) async {
    await open(
      t,
      seed: (r) async {
        final id = await r.startPlan('tema:ansiedade', '2026-12-18');
        for (var d = 1; d <= 6; d++) {
          await r.setPlanDayDone(id, d, true);
        }
      },
    );
    await openTopical(t, 'Ansiedade');
    await tapAndFlush(t, find.text('Ler o dia 7'));
    await scrollTo(t, find.text('Concluí o dia 7'));
    await tapAndFlush(t, find.text('Concluí o dia 7'));
    expect(find.text('Plano concluído! 🎉'), findsOneWidget);
  });

  testWidgets('Hoje mostra o plano por tema atual', (t) async {
    await open(
      t,
      toPlans: false,
      seed: (r) => r.startPlan('tema:luto', '2026-12-25'),
    );
    await scrollTo(t, find.text('Luto'));
    await tapAndFlush(t, find.text('Ler o dia 1'));
    expect(find.text('Eclesiastes 3:1-8'), findsOneWidget);
  });

  testWidgets('sem Apoiador, a Hoje mostra o plano grátis, não o por tema', (
    t,
  ) async {
    await open(
      t,
      toPlans: false,
      billing: FakeBilling(),
      seed: (r) async {
        await r.startPlan('gospels30', '2026-12-01');
        await r.startPlan('tema:luto', '2026-12-20');
      },
    );
    final card = find.text('Evangelhos em 30 dias');
    await scrollTo(t, card);
    expect(card, findsOneWidget);
    expect(find.text('Luto', skipOffstage: false), findsNothing);
  });

  testWidgets('assinatura vencida: progresso guardado, oferta ao tocar', (
    t,
  ) async {
    final db = await open(
      t,
      toPlans: false,
      billing: FakeBilling(),
      seed: (r) async {
        final id = await r.startPlan('tema:luto', '2026-12-20');
        await r.setPlanDayDone(id, 1, true);
      },
    );
    await scrollTo(t, find.text('Luto'));
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('plan-card')),
        matching: find.byIcon(Icons.lock_outline),
      ),
      findsOneWidget,
    );
    await tapAndFlush(t, find.text('Ler o dia 2'));
    expect(find.text('Seja Apoiador'), findsOneWidget);
    expect(await db.select(db.planDayCompletions).get(), hasLength(1));
  });
}
