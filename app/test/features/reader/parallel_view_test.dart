import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/app.dart';
import 'package:sarca/core/theme/reader_palette.dart';
import 'package:sarca/data/content/bible_repository.dart';
import 'package:sarca/features/reader/parallel_view.dart';
import 'package:sarca/l10n/app_localizations.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_bible_repository.dart';

Verse v(int n, int end) => Verse(n, end, 'v$n');

Future<void> openBible(
  WidgetTester t, {
  Map<String, Object> prefs = const {},
  FakeBibleRepository? repo,
}) async {
  await t.pumpWidget(
    ProviderScope(
      overrides: await testOverrides(prefs: prefs, repo: repo),
      child: const SarcaApp(),
    ),
  );
  await t.pumpAndSettle();
  await t.tap(find.text('Bíblia'));
  await t.pumpAndSettle();
}

void main() {
  test('alinha combinado e ausente', () {
    final a = alignVerses([v(1, 1), v(2, 2), v(3, 3)], [v(1, 2), v(3, 3)]);
    expect(a.map((x) => x.verse), [1, 2, 3]);
    expect(a[0].right!.verseEnd, 2);
    expect(a[1].left!.verse, 2);
    expect(a[1].right, isNull);
    expect(a[2].left!.text, 'v3');
  });

  test('versículo só de um lado e ordem final', () {
    final a = alignVerses([v(2, 2)], [v(1, 1), v(4, 4)]);
    expect(a.map((x) => x.verse), [1, 2, 4]);
    expect(a[0].left, isNull);
    expect(a[2].left, isNull);
  });

  testWidgets('com 1 tradução o lado a lado some do menu', (t) async {
    await openBible(
      t,
      repo: FakeBibleRepository(translationList: const [kFakeBlivre]),
    );
    await t.tap(find.byTooltip('Mais opções'));
    await t.pumpAndSettle();
    expect(find.text('Tradução'), findsOneWidget);
    expect(find.text('Lado a lado'), findsNothing);
  });

  testWidgets('trocar a tradução muda o texto e a sigla', (t) async {
    await openBible(t);
    await t.tap(find.byTooltip('Mais opções'));
    await t.pumpAndSettle();
    await t.tap(find.text('Tradução'));
    await t.pumpAndSettle();
    await t.tap(find.text('Nova Bíblia Viva'));
    await t.pumpAndSettle();
    expect(find.text('NBV'), findsOneWidget);
    expect(find.textContaining('João 1:1 nbv'), findsOneWidget);
  });

  testWidgets('ativar lado a lado mostra as duas traduções', (t) async {
    await openBible(t);
    await t.tap(find.byTooltip('Mais opções'));
    await t.pumpAndSettle();
    await t.tap(find.text('Lado a lado'));
    await t.pumpAndSettle();
    expect(find.byType(ParallelView), findsOneWidget);
    expect(find.textContaining('João 1:1 blivre'), findsOneWidget);
    expect(find.textContaining('João 1:1 nbv'), findsOneWidget);

    await t.tap(find.byTooltip('Mais opções'));
    await t.pumpAndSettle();
    await t.tap(find.text('Lado a lado'));
    await t.pumpAndSettle();
    expect(find.byType(ParallelView), findsNothing);
  });

  testWidgets('tela estreita empilha, tela larga põe em colunas', (t) async {
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final rows = alignVerses([v(1, 1)], [v(1, 1)]);
    Widget app() => MaterialApp(
      locale: const Locale('pt'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: ParallelView(
          rows: rows,
          leftLabel: 'BLIVRE',
          rightLabel: 'NBV',
          fontSize: 20,
          background: ReaderBackground.sepia,
        ),
      ),
    );
    t.view.physicalSize = const Size(400, 800);
    await t.pumpWidget(app());
    final narrowL = t.getTopLeft(find.textContaining('v1').first);
    final narrowR = t.getTopLeft(find.textContaining('v1').last);
    expect(narrowR.dy, greaterThan(narrowL.dy));

    t.view.physicalSize = const Size(900, 800);
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    final wideL = t.getTopLeft(find.textContaining('v1').first);
    final wideR = t.getTopLeft(find.textContaining('v1').last);
    expect(wideR.dx, greaterThan(wideL.dx));
    expect((wideR.dy - wideL.dy).abs(), lessThan(1));
  });
}
