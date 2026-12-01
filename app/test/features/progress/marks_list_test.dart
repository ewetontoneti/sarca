import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/features/reader/verse_list.dart';

import '../../helpers/user_app.dart';

Future<void> openList(WidgetTester t, String title) async {
  await t.tap(find.text('Eu'));
  await t.pumpAndSettle();
  await t.scrollUntilVisible(find.text(title), 200);
  await t.tap(find.text(title));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('lista de destaques abre o versículo no leitor', (t) async {
    await pumpUserApp(
      t,
      seed: (r) => r.setHighlight((book: 43, chapter: 3, verse: 2), 1),
    );
    await openList(t, 'Destaques');
    expect(find.text('João 3:2'), findsOneWidget);
    expect(find.text('João 3:2 blivre'), findsOneWidget);

    await t.tap(find.text('João 3:2'));
    await t.pumpAndSettle();
    expect(find.text('João 3'), findsOneWidget); // título do leitor
    final v = t
        .widgetList<VerseText>(find.byType(VerseText))
        .firstWhere((w) => w.verse.verse == 2);
    expect(v.highlightColor, isNotNull);
  });

  testWidgets('lista de anotações mostra o texto da nota', (t) async {
    await pumpUserApp(
      t,
      seed: (r) => r.saveNote((book: 1, chapter: 1, verse: 1), 'No princípio'),
    );
    await openList(t, 'Anotações');
    expect(find.text('Gênesis 1:1'), findsOneWidget);
    expect(find.text('No princípio'), findsOneWidget);
  });

  testWidgets('lista vazia mostra mensagem', (t) async {
    await pumpUserApp(t);
    await openList(t, 'Favoritos');
    expect(find.textContaining('Nada por aqui ainda'), findsOneWidget);
  });
}
