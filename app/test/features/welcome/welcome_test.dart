import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/features/account/consent_screen.dart';
import 'package:sarca/features/shell/home_shell.dart';
import 'package:sarca/features/today/today_screen.dart';
import 'package:sarca/features/welcome/welcome_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_auth.dart';
import '../../helpers/fake_notifier.dart';
import '../../helpers/user_app.dart';

// Boas-vindas da 1ª abertura (1.0.1). Os outros testes já entram com
// 'welcome.done' gravado; aqui o app abre como instalação nova.
void main() {
  testWidgets('instalação nova abre nas boas-vindas', (t) async {
    await pumpUserApp(t, welcomeDone: false);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.text('Bem-vindo ao Sarça'), findsOneWidget);
    expect(find.byType(HomeShell), findsNothing);
  });

  testWidgets('quem atualiza da 1.0.0 não vê as boas-vindas', (t) async {
    await pumpUserApp(
      t,
      welcomeDone: false,
      prefs: {'app.sessions': 3, 'reader.lastBook': 40},
    );
    expect(find.byType(WelcomeScreen), findsNothing);
    expect(find.byType(TodayScreen), findsOneWidget);
  });

  testWidgets('Pular leva à aba Hoje e grava que já viu', (t) async {
    await pumpUserApp(t, welcomeDone: false);
    await t.tap(find.text('Pular'));
    await t.pumpAndSettle();
    expect(find.byType(TodayScreen), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('welcome.done'), isTrue);
  });

  testWidgets('A+ no passo 1 aumenta a letra', (t) async {
    await pumpUserApp(t, welcomeDone: false, prefs: {'reader.fontSize': 20.0});
    await t.tap(find.byTooltip('Aumentar letra'));
    await t.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getDouble('reader.fontSize'), 22.0);
  });

  testWidgets('fechar no meio mostra as boas-vindas de novo', (t) async {
    await pumpUserApp(t, welcomeDone: false);
    await t.tap(find.text('Continuar'));
    await t.pumpAndSettle();
    // Remonta o app com as mesmas preferências (como abrir de novo).
    final prefs = await SharedPreferences.getInstance();
    final saved = <String, Object>{
      for (final k in prefs.getKeys()) k: prefs.get(k)!,
    };
    await t.pumpWidget(const SizedBox());
    await pumpUserApp(t, welcomeDone: false, prefs: saved);
    expect(find.text('Bem-vindo ao Sarça'), findsOneWidget);
  });

  Future<void> toStep(WidgetTester t, int step) async {
    if (step >= 2) {
      await t.tap(find.text('Continuar'));
      await t.pumpAndSettle();
    }
    if (step >= 3) {
      await t.tap(find.text('Agora não'));
      await t.pumpAndSettle();
    }
  }

  testWidgets('passo 2: Quero receber liga o versículo do dia', (t) async {
    final notifier = FakeNotifier(granted: false);
    await pumpUserApp(t, welcomeDone: false, notifier: notifier);
    await toStep(t, 2);
    await t.tap(find.text('Quero receber'));
    await t.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('notif.verseOn'), isTrue);
    expect(notifier.permissionRequests, 1);
    expect(find.text('Guarde seu progresso'), findsOneWidget);
  });

  testWidgets('passo 2: permissão negada segue em frente', (t) async {
    final notifier = FakeNotifier(granted: false, grantOnRequest: false);
    await pumpUserApp(t, welcomeDone: false, notifier: notifier);
    await toStep(t, 2);
    await t.tap(find.text('Quero receber'));
    await t.pumpAndSettle();
    expect(find.text('Guarde seu progresso'), findsOneWidget);
  });

  testWidgets('passo 2: Agora não deixa o aviso desligado', (t) async {
    await pumpUserApp(t, welcomeDone: false);
    await toStep(t, 2);
    await t.tap(find.text('Agora não'));
    await t.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('notif.verseOn'), isFalse);
    expect(prefs.getBool('notif.asked'), isTrue);
    expect(find.text('Guarde seu progresso'), findsOneWidget);
  });

  testWidgets('passo 3: entrar com Google volta para Hoje', (t) async {
    final auth = FakeAuth();
    await pumpUserApp(t, welcomeDone: false, auth: auth);
    await toStep(t, 3);
    await t.tap(find.text('Entrar'));
    await t.pumpAndSettle();
    expect(find.byType(ConsentScreen), findsOneWidget);
    await tapAndFlush(t, find.byKey(const ValueKey('consent-google')));
    expect(auth.signedIn, isNotNull);
    expect(find.byType(TodayScreen), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('welcome.done'), isTrue);
  });

  testWidgets('passo 3: sem internet avisa e fica na tela de entrar', (
    t,
  ) async {
    final auth = FakeAuth()..offline = true;
    await pumpUserApp(t, welcomeDone: false, auth: auth);
    await toStep(t, 3);
    await t.tap(find.text('Entrar'));
    await t.pumpAndSettle();
    await tapAndFlush(t, find.byKey(const ValueKey('consent-google')));
    expect(find.byType(ConsentScreen), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('passo 3: Começar sem conta vai para Hoje', (t) async {
    await pumpUserApp(t, welcomeDone: false);
    await toStep(t, 3);
    await t.tap(find.text('Começar sem conta'));
    await t.pumpAndSettle();
    expect(find.byType(TodayScreen), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('welcome.done'), isTrue);
  });

  testWidgets('passo 1 com letra máxima rola sem estourar', (t) async {
    await pumpUserApp(t, welcomeDone: false, prefs: {'reader.fontSize': 40.0});
    expect(t.takeException(), isNull);
    await t.scrollUntilVisible(
      find.text('Continuar'),
      200,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await t.tap(find.text('Continuar'));
    await t.pumpAndSettle();
    expect(find.text('Um versículo por dia'), findsOneWidget);
  });

  testWidgets('passo 3: desistir na escolha da conta fica na tela de entrar', (
    t,
  ) async {
    final auth = FakeAuth()..nextGoogle = null;
    await pumpUserApp(t, welcomeDone: false, auth: auth);
    await toStep(t, 3);
    await t.tap(find.text('Entrar'));
    await t.pumpAndSettle();
    await tapAndFlush(t, find.byKey(const ValueKey('consent-google')));
    expect(find.byType(ConsentScreen), findsOneWidget);
  });
}
