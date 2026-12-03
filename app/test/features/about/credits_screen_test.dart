import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/app.dart';
import 'package:sarca/data/content/bible_repository.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_bible_repository.dart';

Future<void> openCredits(WidgetTester t, FakeBibleRepository repo) async {
  await t.pumpWidget(
    ProviderScope(
      overrides: await testOverrides(repo: repo),
      child: const SarcaApp(),
    ),
  );
  await t.pumpAndSettle();
  await t.tap(find.text('Eu'));
  await t.pumpAndSettle();
  // A aba Hoje continua montada atrás: rola a lista certa até o item.
  await t.ensureVisible(
    find.text('Créditos e licenças', skipOffstage: false),
  );
  await t.pumpAndSettle();
  await t.tap(find.text('Créditos e licenças'));
  await t.pumpAndSettle();
}

Future<void> scrollTo(WidgetTester t, Finder f) =>
    t.scrollUntilVisible(f, 300, scrollable: find.byType(Scrollable).first);

void main() {
  testWidgets('atribuição e licença de cada tradução do banco', (t) async {
    await openCredits(t, FakeBibleRepository());
    expect(find.text('Bíblia Livre'), findsOneWidget);
    expect(find.textContaining('Diego Santos'), findsOneWidget);
    expect(find.textContaining('CC BY 3.0 BR'), findsOneWidget);
    await scrollTo(t, find.text('Nova Bíblia Viva'));
    expect(find.textContaining('CC BY-SA 4.0'), findsOneWidget);
    expect(find.textContaining('Biblica, Inc.'), findsOneWidget);
  });

  testWidgets('lista as alterações feitas no texto (arquivo do app)', (
    t,
  ) async {
    await openCredits(t, FakeBibleRepository());
    await scrollTo(t, find.textContaining('Zacarias 7:13'));
    expect(find.textContaining('Zacarias 7:13'), findsOneWidget);
  });

  testWidgets(
    'tradução sem arquivo de alterações mostra "Nenhuma alteração."',
    (t) async {
      const other = Translation(
        id: 'xyz',
        name: 'Outra',
        shortName: 'OUT',
        license: 'Domínio público',
        attribution: 'Ninguém',
        sourceUrl: 'https://exemplo',
      );
      await openCredits(t, FakeBibleRepository(translationList: const [other]));
      expect(find.text('Nenhuma alteração.'), findsOneWidget);
    },
  );

  testWidgets('Créditos mostra OpenBible.info e CC BY 4.0', (t) async {
    await openCredits(t, FakeBibleRepository());
    await scrollTo(t, find.textContaining('OpenBible.info'));
    expect(find.text('Referências cruzadas'), findsOneWidget);
    expect(find.textContaining('CC BY 4.0'), findsOneWidget);
  });

  testWidgets('fontes e licenças dos componentes', (t) async {
    await openCredits(t, FakeBibleRepository());
    await scrollTo(t, find.textContaining('Atkinson Hyperlegible'));
    expect(find.textContaining('Open Font License'), findsWidgets);
    await scrollTo(t, find.textContaining('Bricolage Grotesque'));
    expect(find.textContaining('Bricolage Grotesque'), findsWidgets);
    await scrollTo(t, find.text('Licenças dos componentes do app'));
    expect(find.text('Licenças dos componentes do app'), findsOneWidget);
  });
}
