import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/features/share/share_sheet.dart';

import '../../helpers/fake_bible_repository.dart';
import '../../helpers/fake_share_service.dart';
import '../../helpers/fixed_clock.dart';
import '../../helpers/user_app.dart';

late FakeShareService share;

Future<void> open(WidgetTester t, {DateTime? now}) async {
  share = FakeShareService();
  await pumpUserApp(
    t,
    share: share,
    clock: now == null ? null : FixedClock(now),
    // Lc 2:11 precisa de capítulos com mais de 11 versículos.
    repo: FakeBibleRepository(versesPerChapter: 12),
  );
}

final shareButton = find.widgetWithText(FilledButton, 'Compartilhar');
Finder template(String id) => find.byKey(ValueKey('template-$id'));

/// Abre a folha pelo botão Compartilhar do cartão do versículo do dia.
Future<void> shareFromCard(WidgetTester t) async {
  final button = find.widgetWithText(TextButton, 'Compartilhar');
  await t.ensureVisible(button);
  await t.pumpAndSettle();
  await t.tap(button);
  await t.pumpAndSettle();
  expect(find.byType(ShareSheet), findsOneWidget);
}

void main() {
  testWidgets('ações do versículo → Compartilhar imagem abre os 6 modelos; '
      'Compartilhar chama o serviço com o modelo escolhido', (t) async {
    await open(t);
    await t.tap(find.text('Bíblia'));
    await t.pumpAndSettle();
    await t.tap(find.textContaining('João 1:2 blivre').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Compartilhar imagem'));
    await t.pumpAndSettle();
    expect(find.byType(ShareSheet), findsOneWidget);
    for (final id in ['brasa', 'areia', 'sepia', 'noite', 'chama']) {
      expect(template(id), findsOneWidget, reason: id);
    }
    await t.scrollUntilVisible(
      template('simples'),
      80,
      scrollable: find
          .descendant(
            of: find.byType(ShareSheet),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(template('simples'), findsOneWidget);
    await t.tap(template('noite'));
    await t.pumpAndSettle();
    await t.tap(shareButton);
    await t.pumpAndSettle();
    expect(share.calls, hasLength(1));
    expect(share.calls.single.template.id, 'noite');
    expect(share.calls.single.text, 'João 1:2 blivre');
    expect(share.calls.single.reference, 'João 1:2 · BLIVRE');
  });

  testWidgets('cartão do versículo do dia tem Compartilhar com o texto do '
      'cartão', (t) async {
    await open(t, now: DateTime(2026, 12, 25, 9));
    await shareFromCard(t);
    await t.tap(shareButton);
    await t.pumpAndSettle();
    expect(share.calls.single.text, 'Lucas 2:11 blivre');
    expect(share.calls.single.reference, 'Lucas 2:11 · BLIVRE');
    expect(share.calls.single.template.id, 'brasa');
  });

  testWidgets('o último modelo usado vem selecionado na próxima vez', (
    t,
  ) async {
    await open(t, now: DateTime(2026, 12, 25, 9));
    await shareFromCard(t);
    await t.tap(template('sepia'));
    await t.pumpAndSettle();
    Navigator.of(t.element(find.byType(ShareSheet))).pop();
    await t.pumpAndSettle();
    expect(find.byType(ShareSheet), findsNothing);

    await shareFromCard(t);
    await t.tap(shareButton);
    await t.pumpAndSettle();
    expect(share.calls.single.template.id, 'sepia');
  });
}
