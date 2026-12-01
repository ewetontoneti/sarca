import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/features/progress/marks_list_screen.dart';
import 'package:sarca/features/reader/book_picker_screen.dart';
import 'package:sarca/features/reader/chapter_picker_screen.dart';
import 'package:sarca/features/search/search_screen.dart';

import '../../helpers/user_app.dart';

Future<void> settleHighlight(WidgetTester t) async {
  await t.pump(const Duration(seconds: 3));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('X dos seletores volta direto à leitura', (t) async {
    await pumpUserApp(t);
    await t.tap(find.text('Bíblia'));
    await t.pumpAndSettle();
    await t.tap(find.text('João 1'));
    await t.pumpAndSettle();
    await t.tap(find.text('Gênesis'));
    await t.pumpAndSettle();
    expect(find.byType(ChapterPickerScreen), findsOneWidget);
    await t.tap(find.byTooltip('Voltar à leitura'));
    await t.pumpAndSettle();
    expect(find.byType(ChapterPickerScreen), findsNothing);
    expect(find.byType(BookPickerScreen), findsNothing);
    expect(find.text('João 1'), findsOneWidget);
  });

  testWidgets('leitor aberto pela lista tem seta que volta à lista', (t) async {
    await pumpUserApp(
      t,
      seed: (r) => r.toggleFavorite((book: 43, chapter: 3, verse: 16)),
    );
    await t.tap(find.text('Eu'));
    await t.pumpAndSettle();
    await t.tap(find.text('Favoritos'));
    await t.pumpAndSettle();
    await t.tap(find.text('João 3:16'));
    await t.pumpAndSettle();
    await settleHighlight(t);
    expect(find.text('João 3'), findsOneWidget);

    await t.tap(find.byTooltip('Voltar'));
    await t.pumpAndSettle();
    expect(find.byType(MarksListScreen), findsOneWidget);
    expect(find.text('João 3:16'), findsOneWidget);

    // Pela aba, o leitor não mostra a seta.
    await t.tap(find.text('Bíblia'));
    await t.pumpAndSettle();
    expect(find.byTooltip('Voltar'), findsNothing);
  });

  testWidgets('voltar do Android no leitor também volta à lista', (t) async {
    await pumpUserApp(
      t,
      seed: (r) => r.toggleFavorite((book: 43, chapter: 3, verse: 16)),
    );
    await t.tap(find.text('Eu'));
    await t.pumpAndSettle();
    await t.tap(find.text('Favoritos'));
    await t.pumpAndSettle();
    await t.tap(find.text('João 3:16'));
    await t.pumpAndSettle();
    await settleHighlight(t);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byType(MarksListScreen), findsOneWidget);
  });

  testWidgets('voltar do leitor reabre a busca com o mesmo texto', (t) async {
    await pumpUserApp(t);
    await t.tap(find.text('Bíblia'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Buscar'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'jo 3 16');
    await t.pump(const Duration(milliseconds: 350));
    await t.pumpAndSettle();
    await t.tap(find.text('Ir para João 3:16'));
    await t.pumpAndSettle();
    await settleHighlight(t);

    await t.tap(find.byTooltip('Voltar'));
    await t.pumpAndSettle();
    expect(find.byType(SearchScreen), findsOneWidget);
    expect(find.text('jo 3 16'), findsOneWidget);
    expect(find.text('Ir para João 3:16'), findsOneWidget);
  });
}
