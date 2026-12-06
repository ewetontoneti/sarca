import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/router.dart';

import '../../helpers/fake_billing.dart';
import '../../helpers/user_app.dart';

ProviderContainer containerOf(WidgetTester t) =>
    ProviderScope.containerOf(t.element(find.byType(Scaffold).first));

Future<void> go(WidgetTester t, String route) async {
  containerOf(t).read(routerProvider).push(route);
  await t.pumpAndSettle();
}

Future<void> scrollTo(WidgetTester t, Finder f) =>
    t.scrollUntilVisible(f, 300, scrollable: find.byType(Scrollable).last);

void main() {
  testWidgets('Apoiador mostra termos e privacidade, que abrem o site', (
    t,
  ) async {
    final opened = <Uri>[];
    await pumpUserApp(
      t,
      billing: FakeBilling(),
      launcher: (u) async {
        opened.add(u);
        return true;
      },
    );
    await go(t, '/apoiador');
    for (final link in ['Termos de uso', 'Política de privacidade']) {
      await scrollTo(t, find.text(link));
      await t.tap(find.text(link));
      await t.pumpAndSettle();
    }
    expect(opened.map((u) => u.path.split('/').last), [
      'termos.html',
      'privacidade.html',
    ]);
    await scrollTo(t, find.textContaining('renova sozinha'));
    expect(find.textContaining('renova sozinha'), findsOneWidget);
  });

  testWidgets('no iPhone o cancelamento é nos Ajustes, não na Play', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await pumpUserApp(t, billing: FakeBilling());
      await go(t, '/apoiador');
      final ios = find.text(
        'Cancele quando quiser nos Ajustes do iPhone, em Assinaturas.',
      );
      await scrollTo(t, ios);
      expect(ios, findsOneWidget);
      expect(find.textContaining('Play Store'), findsNothing);
      expect(find.text('Imagens e widget premium'), findsNothing);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('no iPhone a aparência não mostra o widget', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await pumpUserApp(t);
      containerOf(t).read(routerProvider).go('/eu/aparencia');
      await t.pumpAndSettle();
      await t.drag(find.byType(Scrollable).last, const Offset(0, -3000));
      await t.pumpAndSettle();
      expect(find.text('Widget da tela inicial'), findsNothing);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
