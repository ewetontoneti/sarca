import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/router.dart';
import 'package:sarca/features/account/auth_port.dart';
import 'package:sarca/features/settings/reader_settings.dart';

import '../../helpers/fake_auth.dart';
import '../../helpers/fake_cloud.dart';
import '../../helpers/user_app.dart';

ProviderContainer containerOf(WidgetTester t) =>
    ProviderScope.containerOf(t.element(find.byType(Scaffold).first));

Future<void> go(WidgetTester t, String route) async {
  containerOf(t).read(routerProvider).go(route);
  await t.pumpAndSettle();
}

Future<void> tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
  await t.pumpAndSettle();
}

int? consentOf(WidgetTester t) =>
    containerOf(t).read(sharedPreferencesProvider).getInt('consent.version');

/// Abre a tela do e-mail e manda o código para [email].
Future<void> sendCode(WidgetTester t, String email) async {
  await go(t, '/eu/conta/consentimento');
  await tap(t, find.text('Concordo e entrar com e-mail'));
  await t.enterText(find.byKey(const ValueKey('email-field')), email);
  await tap(t, find.text('Enviar código'));
}

void main() {
  testWidgets(
    'Android não mostra o botão da Apple; iPhone mostra acima do Google',
    (t) async {
      await pumpUserApp(t, auth: FakeAuth(), cloud: FakeCloud());
      await go(t, '/eu/conta/consentimento');
      expect(find.text('Concordo e entrar com a Apple'), findsNothing);

      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        await go(t, '/eu/conta');
        await go(t, '/eu/conta/consentimento');
        final apple = find.text('Concordo e entrar com a Apple');
        final google = find.text('Concordo e entrar com o Google');
        expect(apple, findsOneWidget);
        expect(t.getTopLeft(apple).dy, lessThan(t.getTopLeft(google).dy));
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );

  testWidgets(
    'Apple: entrar grava o consentimento e volta para Conta; cancelar não entra',
    (t) async {
      final auth = FakeAuth()..nextApple = null;
      await pumpUserApp(t, auth: auth, cloud: FakeCloud());
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        await go(t, '/eu/conta/consentimento');
        await tap(t, find.text('Concordo e entrar com a Apple'));
        expect(auth.current, isNull);
        expect(consentOf(t), isNull);

        auth.nextApple = (id: 'u2', email: 'ana@icloud.com', name: 'Ana');
        await go(t, '/eu/conta/consentimento');
        await tap(t, find.text('Concordo e entrar com a Apple'));
        expect(consentOf(t), 1);
        expect(find.text('ana@icloud.com'), findsOneWidget);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );

  testWidgets(
    'consentimento: "Concordo e entrar com e-mail" abre a tela do e-mail (consentimento só ao entrar)',
    (t) async {
      await pumpUserApp(t, auth: FakeAuth(), cloud: FakeCloud());
      await go(t, '/eu/conta/consentimento');
      await tap(t, find.text('Concordo e entrar com e-mail'));
      expect(find.text('Entrar com e-mail'), findsOneWidget);
      expect(find.byKey(const ValueKey('email-field')), findsOneWidget);
      expect(consentOf(t), isNull);
    },
  );

  testWidgets('e-mail inválido não envia e mostra "Confira o e-mail"', (
    t,
  ) async {
    final auth = FakeAuth();
    await pumpUserApp(t, auth: auth, cloud: FakeCloud());
    await sendCode(t, 'ana@gmail');
    expect(find.text('Confira o e-mail'), findsOneWidget);
    expect(auth.codesSent, isEmpty);
  });

  testWidgets('código certo entra e volta para Conta já sincronizando', (
    t,
  ) async {
    final auth = FakeAuth();
    final cloud = FakeCloud();
    await pumpUserApp(
      t,
      auth: auth,
      cloud: cloud,
      seed: (r) => r.setHighlight((book: 43, chapter: 3, verse: 16), 2),
    );
    await sendCode(t, ' Ana@Gmail.com ');
    expect(auth.codesSent, ['ana@gmail.com']);
    expect(find.textContaining('ana@gmail.com'), findsOneWidget);
    await t.enterText(
      find.byKey(const ValueKey('code-field')),
      FakeAuth.kFakeCode,
    );
    await tap(t, find.widgetWithText(FilledButton, 'Entrar'));
    expect(consentOf(t), 1);
    expect(find.text('Sincronizado agora'), findsOneWidget);
    expect(cloud.records.keys, contains('highlight|43:3:16'));
  });

  testWidgets(
    'código errado mostra "Código errado ou vencido" e deixa tentar de novo',
    (t) async {
      final auth = FakeAuth();
      await pumpUserApp(t, auth: auth, cloud: FakeCloud());
      await sendCode(t, 'ana@gmail.com');
      await t.enterText(find.byKey(const ValueKey('code-field')), '000000');
      await tap(t, find.widgetWithText(FilledButton, 'Entrar'));
      expect(find.text('Código errado ou vencido'), findsOneWidget);
      expect(auth.current, isNull);
      await t.enterText(
        find.byKey(const ValueKey('code-field')),
        FakeAuth.kFakeCode,
      );
      await tap(t, find.widgetWithText(FilledButton, 'Entrar'));
      expect(auth.current, isNotNull);
    },
  );

  testWidgets(
    '"Reenviar código" só aparece depois de 60 s; "Usar outro e-mail" volta',
    (t) async {
      final auth = FakeAuth();
      await pumpUserApp(t, auth: auth, cloud: FakeCloud());
      await sendCode(t, 'ana@gmail.com');
      expect(find.text('Reenviar código'), findsNothing);
      await t.pump(const Duration(seconds: 30));
      expect(find.text('Reenviar código'), findsNothing);
      await t.pump(const Duration(seconds: 31));
      await tap(t, find.text('Reenviar código'));
      expect(auth.codesSent, ['ana@gmail.com', 'ana@gmail.com']);
      await tap(t, find.text('Usar outro e-mail'));
      expect(find.byKey(const ValueKey('email-field')), findsOneWidget);
      expect(find.byKey(const ValueKey('code-field')), findsNothing);
    },
  );

  testWidgets(
    'sem internet ao enviar: "Sem internet agora", sem tela de erro',
    (t) async {
      final auth = FakeAuth()..offline = true;
      await pumpUserApp(t, auth: auth, cloud: FakeCloud());
      await sendCode(t, 'ana@gmail.com');
      expect(find.textContaining('Sem internet agora'), findsOneWidget);
      expect(find.byKey(const ValueKey('email-field')), findsOneWidget);
    },
  );

  testWidgets(
    'erro inesperado ao mandar o código: aviso e continua no 1º passo',
    (t) async {
      final auth = FakeAuth()..unexpected = StateError('falha do servidor');
      await pumpUserApp(t, auth: auth, cloud: FakeCloud());
      await sendCode(t, 'ana@gmail.com');
      expect(
        find.textContaining('Não foi possível entrar agora'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('email-field')), findsOneWidget);
    },
  );

  testWidgets('conta de revisão aceita senha longa com letras', (t) async {
    final auth = FakeAuth();
    await pumpUserApp(t, auth: auth, cloud: FakeCloud());
    await sendCode(t, reviewEmail);
    await t.enterText(
      find.byKey(const ValueKey('code-field')),
      'Rev-9xK2mP4qL7wZ',
    );
    await tap(t, find.widgetWithText(FilledButton, 'Entrar'));
    expect(auth.lastCode, 'Rev-9xK2mP4qL7wZ');
  });

  testWidgets('e-mail comum continua só com 6 números', (t) async {
    final auth = FakeAuth();
    await pumpUserApp(t, auth: auth, cloud: FakeCloud());
    await sendCode(t, 'ana@gmail.com');
    await t.enterText(find.byKey(const ValueKey('code-field')), 'ab1234567');
    await tap(t, find.widgetWithText(FilledButton, 'Entrar'));
    expect(auth.lastCode, '123456');
  });
}
