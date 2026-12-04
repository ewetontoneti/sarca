import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/router.dart';
import 'package:sarca/features/account/sync_scheduler.dart';
import 'package:sarca/features/settings/reader_settings.dart';
import 'package:sarca/features/shell/me_screen.dart';

import '../../helpers/fake_auth.dart';
import '../../helpers/fake_cloud.dart';
import '../../helpers/user_app.dart';

const jo316 = (book: 43, chapter: 3, verse: 16);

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

const consented = <String, Object>{
  'consent.version': 1,
  'consent.at': '2026-12-01T09:00:00.000Z',
};

void main() {
  testWidgets(
    'logado sem consentimento: nada sobe até concordar na tela de Conta',
    (t) async {
      final auth = FakeAuth(
        signedIn: (id: 'u1', email: 'ana@gmail.com', name: null),
      );
      final cloud = FakeCloud();
      await pumpUserApp(
        t,
        auth: auth,
        cloud: cloud,
        seed: (r) => r.setHighlight(jo316, 2),
      );
      await go(t, '/eu/conta');
      await tap(t, find.text('Sincronizar agora'));
      expect(cloud.records, isEmpty);
      await tap(t, find.text('Concordo e guardar na nuvem'));
      expect(
        containerOf(
          t,
        ).read(sharedPreferencesProvider).getInt('consent.version'),
        1,
      );
      expect(
        cloud.records.keys,
        containsAll(['highlight|43:3:16', 'consent|v1']),
      );
    },
  );

  testWidgets('Eu → Conta sem login mostra "Entrar" e o que sobe/não sobe', (
    t,
  ) async {
    await pumpUserApp(t, auth: FakeAuth(), cloud: FakeCloud());
    await go(t, '/eu');
    await t.scrollUntilVisible(
      find.text('Conta'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(MeScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tap(t, find.text('Conta'));
    expect(find.text('Entrar'), findsOneWidget);
    expect(find.textContaining('destaques, notas, favoritos'), findsOneWidget);
    expect(
      find.text('Seu diário de oração nunca sai deste aparelho.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'consentimento: "Concordo e entrar com o Google" grava a versão, entra e sobe os dados',
    (t) async {
      final cloud = FakeCloud();
      await pumpUserApp(
        t,
        auth: FakeAuth(),
        cloud: cloud,
        seed: (r) => r.setHighlight(jo316, 2),
      );
      await go(t, '/eu/conta/consentimento');
      expect(find.text('Proteja seu progresso'), findsOneWidget);
      await tap(t, find.text('Concordo e entrar com o Google'));
      final prefs = containerOf(t).read(sharedPreferencesProvider);
      expect(prefs.getInt('consent.version'), 1);
      expect(find.text('ana@gmail.com'), findsOneWidget);
      expect(find.text('Sincronizado agora'), findsOneWidget);
      expect(
        cloud.records.keys,
        containsAll(['highlight|43:3:16', 'consent|v1']),
      );
    },
  );

  testWidgets('"Agora não" volta para Conta sem entrar', (t) async {
    final auth = FakeAuth();
    await pumpUserApp(t, auth: auth, cloud: FakeCloud());
    await go(t, '/eu/conta/consentimento');
    await t.scrollUntilVisible(
      find.text('Agora não'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tap(t, find.text('Agora não'));
    expect(auth.current, isNull);
    expect(find.text('Entrar'), findsOneWidget);
    final prefs = containerOf(t).read(sharedPreferencesProvider);
    expect(prefs.getInt('consent.version'), isNull);
  });

  testWidgets('cancelar a escolha da conta Google volta para Conta sem erro', (
    t,
  ) async {
    final auth = FakeAuth()..nextGoogle = null;
    await pumpUserApp(t, auth: auth, cloud: FakeCloud());
    await go(t, '/eu/conta/consentimento');
    await tap(t, find.text('Concordo e entrar com o Google'));
    expect(find.text('Entrar'), findsOneWidget);
    final prefs = containerOf(t).read(sharedPreferencesProvider);
    expect(prefs.getInt('consent.version'), isNull);
  });

  testWidgets('sem internet ao entrar: aviso, sem tela de erro', (t) async {
    final auth = FakeAuth()..offline = true;
    await pumpUserApp(t, auth: auth, cloud: FakeCloud());
    await go(t, '/eu/conta/consentimento');
    await tap(t, find.text('Concordo e entrar com o Google'));
    expect(find.textContaining('Sem internet agora'), findsOneWidget);
    expect(find.text('Proteja seu progresso'), findsOneWidget);
  });

  testWidgets('erro inesperado ao entrar com o Google: aviso, sem tela de erro',
      (t) async {
    final auth = FakeAuth()..unexpected = StateError('falha do Google');
    await pumpUserApp(t, auth: auth, cloud: FakeCloud());
    await go(t, '/eu/conta/consentimento');
    await tap(t, find.text('Concordo e entrar com o Google'));
    expect(find.textContaining('Não foi possível entrar agora'), findsOneWidget);
    expect(find.text('Concordo e entrar com o Google'), findsOneWidget);
  });

  testWidgets('Sair mantém destaques e notas no aparelho', (t) async {
    final auth = FakeAuth(
      signedIn: (id: 'u1', email: 'ana@gmail.com', name: null),
    );
    final db = await pumpUserApp(
      t,
      auth: auth,
      cloud: FakeCloud(),
      seed: (r) async {
        await r.setHighlight(jo316, 2);
        await r.saveNote(jo316, 'Deus amou');
      },
    );
    await go(t, '/eu/conta');
    await tap(t, find.text('Sair'));
    expect(auth.signOuts, 1);
    expect(find.text('Entrar'), findsOneWidget);
    expect(await db.select(db.highlights).get(), hasLength(1));
    expect(await db.select(db.notes).get(), hasLength(1));
  });

  testWidgets(
    'Excluir conta: confirmação → apaga a nuvem → sai e avisa que o aparelho mantém a cópia',
    (t) async {
      final auth = FakeAuth(
        signedIn: (id: 'u1', email: 'ana@gmail.com', name: null),
      );
      final cloud = FakeCloud();
      final db = await pumpUserApp(
        t,
        auth: auth,
        cloud: cloud,
        prefs: consented,
        seed: (r) => r.setHighlight(jo316, 2),
      );
      await go(t, '/eu/conta');
      await tap(t, find.text('Sincronizar agora'));
      expect(cloud.records, isNotEmpty);
      await tap(t, find.widgetWithText(TextButton, 'Excluir conta'));
      expect(
        find.textContaining('Isso apaga seus dados da nuvem'),
        findsOneWidget,
      );
      await tap(t, find.widgetWithText(TextButton, 'Excluir conta').last);
      expect(cloud.deleteCalls, 1);
      expect(cloud.records, isEmpty);
      expect(auth.current, isNull);
      expect(find.textContaining('Conta excluída'), findsOneWidget);
      expect(await db.select(db.highlights).get(), hasLength(1));
    },
  );

  testWidgets(
    'Excluir conta com a resposta perdida: confere a conta, sai e avisa',
    (t) async {
      final auth = FakeAuth(
        signedIn: (id: 'u1', email: 'ana@gmail.com', name: null),
      );
      final cloud = FakeCloud()..deleteResponseLost = true;
      await pumpUserApp(t, auth: auth, cloud: cloud, prefs: consented);
      await go(t, '/eu/conta');
      await tap(t, find.widgetWithText(TextButton, 'Excluir conta'));
      await tap(t, find.widgetWithText(TextButton, 'Excluir conta').last);
      expect(auth.current, isNull);
      expect(find.textContaining('Conta excluída'), findsOneWidget);
    },
  );

  testWidgets(
    'Excluir conta sem internet: continua na conta e avisa que não deu',
    (t) async {
      final auth = FakeAuth(
        signedIn: (id: 'u1', email: 'ana@gmail.com', name: null),
      );
      final cloud = FakeCloud()..offline = true;
      await pumpUserApp(t, auth: auth, cloud: cloud, prefs: consented);
      await go(t, '/eu/conta');
      await tap(t, find.widgetWithText(TextButton, 'Excluir conta'));
      await tap(t, find.widgetWithText(TextButton, 'Excluir conta').last);
      expect(auth.current, isNotNull);
      expect(find.text('Conta excluída'), findsNothing);
    },
  );

  testWidgets(
    'sem internet: Conta mostra "Não foi possível sincronizar agora"',
    (t) async {
      final auth = FakeAuth(
        signedIn: (id: 'u1', email: 'ana@gmail.com', name: null),
      );
      final cloud = FakeCloud()..offline = true;
      await pumpUserApp(t, auth: auth, cloud: cloud, prefs: consented);
      await go(t, '/eu/conta');
      await tap(t, find.text('Sincronizar agora'));
      expect(find.text('Não foi possível sincronizar agora'), findsOneWidget);
      expect(find.text('Sincronizar agora'), findsOneWidget);
    },
  );

  testWidgets(
    'SyncScheduler: 5 mudanças em 1 s viram uma sincronização 3 s depois',
    (t) async {
      var runs = 0;
      final s = SyncScheduler(() async => runs++);
      addTearDown(s.dispose);
      for (var i = 0; i < 5; i++) {
        s.changed();
        await t.pump(const Duration(milliseconds: 200));
      }
      expect(runs, 0);
      await t.pump(const Duration(seconds: 3));
      expect(runs, 1);
    },
  );
}
