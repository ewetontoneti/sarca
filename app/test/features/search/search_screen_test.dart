import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/app.dart';
import 'package:sarca/data/content/bible_repository.dart';
import 'package:sarca/features/reader/verse_list.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_bible_repository.dart';

Future<void> openSearch(WidgetTester t, FakeBibleRepository repo) async {
  await t.pumpWidget(
    ProviderScope(
      overrides: await testOverrides(repo: repo),
      child: const SarcaApp(),
    ),
  );
  await t.pumpAndSettle();
  await t.tap(find.text('Bíblia'));
  await t.pumpAndSettle();
  await t.tap(find.byTooltip('Buscar'));
  await t.pumpAndSettle();
}

Future<void> type(WidgetTester t, String text) async {
  await t.enterText(find.byType(TextField), text);
  await t.pump(const Duration(milliseconds: 350));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('referência vira atalho e abre o capítulo', (t) async {
    final repo = FakeBibleRepository();
    await openSearch(t, repo);
    await type(t, 'jo 3 16');
    expect(find.text('Ir para João 3:16'), findsOneWidget);
    await t.tap(find.text('Ir para João 3:16'));
    await t.pumpAndSettle();
    expect(find.text('João 3'), findsOneWidget);
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('busca com debounce: só a última consulta vai ao banco', (
    t,
  ) async {
    final repo = FakeBibleRepository();
    await openSearch(t, repo);
    await t.enterText(find.byType(TextField), 'l');
    await t.pump(const Duration(milliseconds: 100));
    await t.enterText(find.byType(TextField), 'luz');
    await t.pump(const Duration(milliseconds: 350));
    await t.pumpAndSettle();
    expect(repo.searches, ['luz']);
    expect(find.text('Nenhum resultado'), findsOneWidget);
  });

  testWidgets('termos em negrito e contagem', (t) async {
    final repo = FakeBibleRepository(
      searchResult: (
        total: 1,
        hits: [
          const SearchHit(
            'blivre',
            1,
            1,
            3,
            'E disse Deus: Haja \u0002luz\u0003; e houve luz.',
          ),
        ],
      ),
    );
    await openSearch(t, repo);
    await type(t, 'luz');
    expect(find.text('1 resultado'), findsOneWidget);
    expect(find.text('Gênesis 1:3'), findsOneWidget);
    final rich = t
        .widgetList<RichText>(find.byType(RichText))
        .firstWhere((r) => r.text.toPlainText().contains('Haja luz;'));
    final bold = <String>[];
    rich.text.visitChildren((s) {
      if (s is TextSpan && s.style?.fontWeight == FontWeight.w700) {
        bold.add(s.text ?? '');
      }
      return true;
    });
    expect(bold, ['luz']);
    expect(rich.text.toPlainText().contains('\u0002'), isFalse);
  });

  testWidgets('acima do limite mostra aviso', (t) async {
    final repo = FakeBibleRepository(
      searchResult: (
        total: 900,
        hits: [
          for (var i = 1; i <= 3; i++) SearchHit('blivre', 1, 1, i, 'texto $i'),
        ],
      ),
    );
    await openSearch(t, repo);
    await type(t, 'e');
    expect(find.text('900 resultados'), findsOneWidget);
    expect(find.text('Mostrando os 500 primeiros'), findsOneWidget);
  });

  testWidgets('tocar num resultado abre o capítulo e destaca o versículo', (
    t,
  ) async {
    final repo = FakeBibleRepository(
      versesPerChapter: 40,
      searchResult: (
        total: 1,
        hits: [
          const SearchHit('blivre', 43, 3, 16, 'Porque \u0002Deus\u0003 amou'),
        ],
      ),
    );
    await openSearch(t, repo);
    await type(t, 'deus');
    await t.tap(find.text('João 3:16'));
    await t.pumpAndSettle();
    expect(find.text('João 3'), findsOneWidget);
    final list = t.widget<VerseList>(find.byType(VerseList));
    expect(list.highlightVerse, 16);
    expect(find.textContaining('João 3:16 blivre'), findsOneWidget);
    expect(
      t.getTopLeft(find.textContaining('João 3:16 blivre')).dy,
      lessThan(600),
    );
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
    expect(t.widget<VerseList>(find.byType(VerseList)).highlightVerse, isNull);
  });

  testWidgets('símbolos não quebram a tela', (t) async {
    final repo = FakeBibleRepository();
    await openSearch(t, repo);
    await type(t, '"(');
    expect(find.text('Nenhum resultado'), findsOneWidget);
  });
}
