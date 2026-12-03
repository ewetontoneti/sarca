import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/features/share/share_sheet.dart';
import 'package:sarca/features/share/share_templates.dart';
import 'package:sarca/features/supporter/supporter.dart';

import '../../helpers/fake_billing.dart';
import '../../helpers/fake_share_service.dart';
import '../../helpers/user_app.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final (hi, lo) = la > lb ? (la, lb) : (lb, la);
  return (hi + 0.05) / (lo + 0.05);
}

List<Color> backgrounds(ShareTemplate t) => switch (t.gradient) {
  LinearGradient(:final colors) => colors,
  _ => [t.background],
};

Finder template(String id) => find.byKey(ValueKey('template-$id'));

/// Abre a folha pelo Compartilhar do cartão do versículo do dia.
Future<void> openSheet(WidgetTester t, FakeBilling billing) async {
  await pumpUserApp(t, billing: billing, share: FakeShareService());
  final button = find.widgetWithText(TextButton, 'Compartilhar');
  await t.ensureVisible(button);
  await t.pumpAndSettle();
  await t.tap(button);
  await t.pumpAndSettle();
  expect(find.byType(ShareSheet), findsOneWidget);
}

Future<void> showTemplate(WidgetTester t, String id) => t.scrollUntilVisible(
  template(id),
  200,
  scrollable: find
      .descendant(
        of: find.byType(ShareSheet),
        matching: find.byType(Scrollable),
      )
      .last,
);

void main() {
  test('40 modelos com ids únicos, os 6 grátis primeiro', () {
    final all = allShareTemplates();
    expect(all, hasLength(40));
    expect(all.map((t) => t.id).toSet(), hasLength(40));
    expect(all.take(6), kShareTemplates);
    expect(all.take(6).every((t) => !t.premium), isTrue);
    expect(all.skip(6).every((t) => t.premium), isTrue);
  });

  test('texto com contraste ≥ 4,5 sobre o fundo em todos', () {
    for (final t in allShareTemplates()) {
      for (final bg in backgrounds(t)) {
        expect(contrast(t.text, bg), greaterThanOrEqualTo(4.5), reason: t.id);
      }
    }
  });

  test('modelo premium guardado volta ao grátis sem Apoiador', () {
    expect(effectiveShareTemplate('aurora', supporter: true).id, 'aurora');
    expect(effectiveShareTemplate('aurora', supporter: false).id, 'brasa');
    expect(effectiveShareTemplate('noite', supporter: false).id, 'noite');
  });

  testWidgets('premium sem Apoiador: cadeado e tocar abre a oferta', (t) async {
    await openSheet(t, FakeBilling());
    await showTemplate(t, 'aurora');
    expect(
      find.descendant(
        of: template('aurora'),
        matching: find.byIcon(Icons.lock_outline),
      ),
      findsOneWidget,
    );
    await t.tap(template('aurora'));
    await t.pumpAndSettle();
    expect(find.text('Seja Apoiador'), findsOneWidget);
  });

  testWidgets('Apoiador escolhe um premium sem cadeado', (t) async {
    await openSheet(
      t,
      FakeBilling(
        current: Supporter(active: true, expiresAt: DateTime.utc(2099)),
      ),
    );
    await showTemplate(t, 'aurora');
    expect(
      find.descendant(
        of: template('aurora'),
        matching: find.byIcon(Icons.lock_outline),
      ),
      findsNothing,
    );
    await t.tap(template('aurora'));
    await t.pumpAndSettle();
    expect(find.text('Seja Apoiador'), findsNothing);
  });
}
