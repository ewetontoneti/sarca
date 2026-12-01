import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/features/reader/book_picker_screen.dart';
import 'package:sarca/app.dart';
import 'package:sarca/core/theme/reader_palette.dart';
import 'package:sarca/data/content/bible_repository.dart';
import 'package:sarca/features/reader/verse_list.dart';
import 'package:sarca/l10n/app_localizations.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_bible_repository.dart';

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
  testWidgets('abre na última posição e desliza para o próximo capítulo', (
    t,
  ) async {
    await openBible(t, prefs: {'reader.lastBook': 43, 'reader.lastChapter': 3});
    expect(find.text('João 3'), findsOneWidget);
    expect(find.text('BLIVRE'), findsOneWidget);
    expect(find.textContaining('João 3:1 blivre'), findsOneWidget);

    await t.fling(find.byType(PageView), const Offset(-500, 0), 1500);
    await t.pumpAndSettle();
    expect(find.text('João 4'), findsOneWidget);
    expect(find.textContaining('João 4:1 blivre'), findsOneWidget);
  });

  testWidgets('desliza para trás', (t) async {
    await openBible(t, prefs: {'reader.lastBook': 40, 'reader.lastChapter': 1});
    await t.fling(find.byType(PageView), const Offset(500, 0), 1500);
    await t.pumpAndSettle();
    expect(find.text('Malaquias 4'), findsOneWidget);
  });

  testWidgets('Apocalipse 22 não tem próxima página', (t) async {
    await openBible(
      t,
      prefs: {'reader.lastBook': 66, 'reader.lastChapter': 22},
    );
    await t.fling(find.byType(PageView), const Offset(-500, 0), 1500);
    await t.pumpAndSettle();
    expect(find.text('Apocalipse 22'), findsOneWidget);
  });

  testWidgets('última posição inválida cai em João 1', (t) async {
    await openBible(
      t,
      prefs: {'reader.lastBook': 43, 'reader.lastChapter': 99},
    );
    expect(find.text('João 1'), findsOneWidget);
  });

  testWidgets('falha ao carregar mostra mensagem e tentar de novo', (t) async {
    final repo = FakeBibleRepository()..failChapters = true;
    await openBible(t, repo: repo);
    expect(find.text('Não foi possível abrir este capítulo.'), findsOneWidget);
    repo.failChapters = false;
    await t.tap(find.text('Tentar de novo'));
    await t.pumpAndSettle();
    expect(find.textContaining('João 1:1 blivre'), findsOneWidget);
  });

  testWidgets('escolher Sl → 23 abre Salmos 23', (t) async {
    await openBible(t);
    await t.tap(find.text('João 1'));
    await t.pumpAndSettle();
    expect(find.text('Antigo Testamento'), findsOneWidget);
    await t.scrollUntilVisible(
      find.text('Salmos'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(BookPickerScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await t.ensureVisible(find.text('Salmos'));
    await t.pumpAndSettle();
    await t.tap(find.text('Salmos'));
    await t.pumpAndSettle();
    await t.tap(find.text('23'));
    await t.pumpAndSettle();
    expect(find.text('Salmos 23'), findsOneWidget);
    expect(find.textContaining('Salmos 23:1 blivre'), findsOneWidget);
  });

  Widget verseListApp(List<Verse> verses, {double scale = 1}) => MaterialApp(
    locale: const Locale('pt'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(scale)),
      child: Scaffold(
        body: VerseList(
          verses: verses,
          fontSize: 40,
          background: ReaderBackground.black,
        ),
      ),
    ),
  );

  testWidgets('fonte 40 + escala 200% sem overflow', (t) async {
    t.view.physicalSize = const Size(720, 1280);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final long = 'E aconteceu que, ' * 20;
    await t.pumpWidget(
      verseListApp([
        for (var i = 1; i <= 30; i++) Verse(i, i, '$long fim $i'),
      ], scale: 2),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  testWidgets('TalkBack: rótulo por versículo e combinado', (t) async {
    final h = t.ensureSemantics();
    await t.pumpWidget(
      verseListApp([
        const Verse(16, 16, 'Porque Deus amou o mundo.'),
        const Verse(18, 19, 'Texto combinado.'),
      ]),
    );
    expect(
      find.bySemanticsLabel(RegExp(r'^Versículo 16: Porque Deus')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp(r'^Versículos 18 a 19: Texto')),
      findsOneWidget,
    );
    expect(find.textContaining('18-19'), findsOneWidget);
    h.dispose();
  });
}
