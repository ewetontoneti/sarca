import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/features/shell/home_shell.dart';
import 'package:sarca/features/today/today_screen.dart';
import 'package:sarca/features/welcome/welcome_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
}
