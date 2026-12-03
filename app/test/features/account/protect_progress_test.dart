import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/features/account/protect_progress_card.dart';
import 'package:sarca/features/settings/reader_settings.dart';

import '../../helpers/fake_auth.dart';
import '../../helpers/fake_cloud.dart';
import '../../helpers/user_app.dart';

final now = DateTime(2026, 12, 1, 10);

bool invite({
  int sessions = 3,
  int streak = 0,
  DateTime? dismissedAt,
  int dismissCount = 0,
  bool signedIn = false,
}) => shouldInviteToProtect(
  sessions: sessions,
  streak: streak,
  dismissedAt: dismissedAt,
  dismissCount: dismissCount,
  signedIn: signedIn,
  now: now,
);

/// Rola a aba Hoje até [f] ficar bem acima da barra de baixo.
Future<void> reveal(WidgetTester t, Finder f) async {
  final list = find.byType(Scrollable).first;
  await t.scrollUntilVisible(f, 300, scrollable: list);
  await Scrollable.ensureVisible(t.element(f), alignment: 0.4);
  await t.pumpAndSettle();
}

void main() {
  test(
    'shouldInviteToProtect: 2 sessões não; 3 sessões sim; sequência 7 sim; logado nunca',
    () {
      expect(invite(sessions: 2), isFalse);
      expect(invite(sessions: 3), isTrue);
      expect(invite(sessions: 1, streak: 6), isFalse);
      expect(invite(sessions: 1, streak: 7), isTrue);
      expect(invite(sessions: 30, streak: 30, signedIn: true), isFalse);
    },
  );

  test('Agora não: some por 14 dias; depois do 2º Agora não, nunca mais', () {
    final yesterday = now.subtract(const Duration(days: 1));
    expect(invite(dismissedAt: yesterday, dismissCount: 1), isFalse);
    final day13 = now.subtract(const Duration(days: 13));
    expect(invite(dismissedAt: day13, dismissCount: 1), isFalse);
    final day14 = now.subtract(const Duration(days: 14));
    expect(invite(dismissedAt: day14, dismissCount: 1), isTrue);
    final long = now.subtract(const Duration(days: 400));
    expect(invite(dismissedAt: long, dismissCount: 2), isFalse);
  });

  testWidgets('2ª abertura não mostra o cartão', (t) async {
    await pumpUserApp(
      t,
      prefs: {'app.sessions': 1},
      auth: FakeAuth(),
      cloud: FakeCloud(),
    );
    expect(find.text('Proteger'), findsNothing);
  });

  testWidgets(
    '3ª abertura mostra o cartão na aba Hoje; Proteger abre o consentimento',
    (t) async {
      await pumpUserApp(
        t,
        prefs: {'app.sessions': 2},
        auth: FakeAuth(),
        cloud: FakeCloud(),
      );
      final container = ProviderScope.containerOf(
        t.element(find.byType(Scaffold).first),
      );
      expect(
        container.read(sharedPreferencesProvider).getInt('app.sessions'),
        3,
      );
      await reveal(t, find.text('Proteger'));
      await t.tap(find.text('Proteger'));
      await t.pumpAndSettle();
      expect(find.text('Concordo e entrar com o Google'), findsOneWidget);
    },
  );

  testWidgets('Agora não no cartão grava a data e a contagem', (t) async {
    await pumpUserApp(
      t,
      prefs: {'app.sessions': 5},
      auth: FakeAuth(),
      cloud: FakeCloud(),
    );
    final card = find.byType(ProtectProgressCard);
    await reveal(
      t,
      find.descendant(of: card, matching: find.text('Agora não')),
    );
    await t.tap(find.descendant(of: card, matching: find.text('Agora não')));
    await t.pumpAndSettle();
    expect(find.text('Proteger'), findsNothing);
    final prefs = ProviderScope.containerOf(
      t.element(find.byType(Scaffold).first),
    ).read(sharedPreferencesProvider);
    expect(prefs.getInt('protect.dismissCount'), 1);
    expect(prefs.getString('protect.dismissedAt'), isNotNull);
  });
}
