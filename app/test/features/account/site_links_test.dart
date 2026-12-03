import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/cloud_config.dart';
import 'package:sarca/core/router.dart';

import '../../helpers/fake_auth.dart';
import '../../helpers/fake_cloud.dart';
import '../../helpers/user_app.dart';

Future<void> open(WidgetTester t, String route, String label) async {
  ProviderScope.containerOf(
    t.element(find.byType(Scaffold).first),
  ).read(routerProvider).go(route);
  await t.pumpAndSettle();
  final f = find.text(label);
  await t.scrollUntilVisible(
    f,
    200,
    scrollable: find
        .descendant(
          of: find.byType(ListView).last,
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  test('o site do Sarça é o do Easypanel, com HTTPS', () {
    expect(kSiteUrl, 'https://sarca-site.gqkqsd.easypanel.host');
  });

  testWidgets('Créditos e Conta têm o link da política de privacidade', (
    t,
  ) async {
    final opened = <Uri>[];
    await pumpUserApp(
      t,
      auth: FakeAuth(),
      cloud: FakeCloud(),
      launcher: (u) async {
        opened.add(u);
        return true;
      },
    );
    await open(t, '/eu/creditos', 'Política de privacidade');
    await open(t, '/eu/creditos', 'Termos de uso');
    await open(t, '/eu/conta', 'Política de privacidade');
    expect(opened, [
      Uri.parse('$kSiteUrl/privacidade.html'),
      Uri.parse('$kSiteUrl/termos.html'),
      Uri.parse('$kSiteUrl/privacidade.html'),
    ]);
  });
}
