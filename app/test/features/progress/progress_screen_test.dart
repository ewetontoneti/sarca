import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/data/user/user_data_repository.dart';

import '../../helpers/user_app.dart';

Future<void> seedOneDay(UserDataRepository r) async {
  await r.setChapterRead(43, 1, true);
  await r.addActivity('2026-12-01', 'chapter');
  await r.unlockAchievement('firstChapter');
}

void main() {
  testWidgets('cartão do Eu mostra sequência e % lida', (t) async {
    await pumpUserApp(t, seed: seedOneDay);
    await t.tap(find.text('Eu'));
    await t.pumpAndSettle();
    expect(find.text('1 dia seguido'), findsOneWidget);
    expect(find.text('0,1% da Bíblia'), findsOneWidget);
  });

  testWidgets('sem leitura o cartão mostra zero', (t) async {
    await pumpUserApp(t);
    await t.tap(find.text('Eu'));
    await t.pumpAndSettle();
    expect(find.text('Nenhum dia seguido'), findsOneWidget);
    expect(find.text('0,0% da Bíblia'), findsOneWidget);
  });

  testWidgets('progresso lista conquistas liberadas e bloqueadas', (t) async {
    final h = t.ensureSemantics();
    await pumpUserApp(t, seed: seedOneDay);
    await t.tap(find.text('Eu'));
    await t.pumpAndSettle();
    await t.tap(find.text('1 dia seguido'));
    await t.pumpAndSettle();

    expect(find.text('Meu progresso'), findsOneWidget);
    expect(find.text('1 capítulo lido'), findsOneWidget);
    expect(find.text('Melhor sequência: 1'), findsOneWidget);
    await t.scrollUntilVisible(
      find.text('A Bíblia inteira'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(
      find.bySemanticsLabel(RegExp(r'^Primeiro capítulo.*conquistada')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp(r'^7 dias seguidos.*bloqueada')),
      findsOneWidget,
    );
    h.dispose();
  });

  testWidgets('dia de graça usado aparece no progresso', (t) async {
    // Segunda 30/11 sem leitura entre domingo 29 e terça 1º: usa a graça.
    await pumpUserApp(
      t,
      seed: (r) async {
        await r.addActivity('2026-11-29', 'chapter');
        await r.addActivity('2026-12-01', 'chapter');
      },
    );
    await t.tap(find.text('Eu'));
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.local_fire_department));
    await t.pumpAndSettle();
    expect(find.text('Dia de graça usado esta semana'), findsOneWidget);
  });
}
