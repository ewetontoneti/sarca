import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/app.dart';
import 'package:sarca/features/shell/me_screen.dart';
import 'package:sarca/features/today/today_screen.dart';

import '../../helpers/app_harness.dart';

void main() {
  testWidgets('4 abas na ordem, começa em Hoje e troca de aba', (t) async {
    await t.pumpWidget(
      ProviderScope(overrides: await testOverrides(), child: const SarcaApp()),
    );
    await t.pumpAndSettle();
    final labels = t
        .widgetList<NavigationDestination>(find.byType(NavigationDestination))
        .map((d) => d.label)
        .toList();
    expect(labels, ['Hoje', 'Bíblia', 'Planos', 'Eu']);
    expect(find.byType(TodayScreen), findsOneWidget);

    await t.tap(find.text('Eu'));
    await t.pumpAndSettle();
    expect(find.byType(MeScreen), findsOneWidget);
    expect(find.text('Leitura', skipOffstage: false), findsOneWidget);
    expect(
      find.text('Créditos e licenças', skipOffstage: false),
      findsOneWidget,
    );
  });

  testWidgets('Eu → Leitura abre os ajustes de leitura', (t) async {
    await t.pumpWidget(
      ProviderScope(overrides: await testOverrides(), child: const SarcaApp()),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Eu'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Leitura'));
    await t.pumpAndSettle();
    await t.tap(find.text('Leitura'));
    await t.pumpAndSettle();
    expect(find.text('Tamanho da letra'), findsOneWidget);
  });
}
