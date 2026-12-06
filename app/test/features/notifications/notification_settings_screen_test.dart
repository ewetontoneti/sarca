import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/features/notifications/notification_settings_screen.dart';
import 'package:sarca/features/notifications/notifier_port.dart';
import 'package:sarca/features/today/devotional_screen.dart';

import '../../helpers/fake_bible_repository.dart';
import '../../helpers/fake_notifier.dart';
import '../../helpers/fixed_clock.dart';
import '../../helpers/user_app.dart';

late FakeNotifier notifier;

Future<void> open(
  WidgetTester t, {
  bool granted = true,
  bool grantOnRequest = true,
  Map<String, Object> prefs = const {},
}) async {
  notifier = FakeNotifier(granted: granted, grantOnRequest: grantOnRequest);
  await pumpUserApp(
    t,
    prefs: prefs,
    notifier: notifier,
    clock: FixedClock(DateTime(2026, 12, 25, 9)),
    repo: FakeBibleRepository(versesPerChapter: 3),
  );
  await flush(t);
}

/// Deixa o banco e o agendamento rodarem fora do relógio falso.
Future<void> flush(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    await t.pump(const Duration(milliseconds: 20));
  }
  await t.pumpAndSettle();
}

Future<void> openSettings(WidgetTester t) async {
  await t.tap(find.text('Eu'));
  await t.pumpAndSettle();
  await t.scrollUntilVisible(
    find.text('Notificações'),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  // Leva o item ao topo: no fim da lista ele fica atrás da barra de abas.
  await t.ensureVisible(find.text('Notificações'));
  await t.pumpAndSettle();
  await t.tap(find.text('Notificações'));
  await flush(t);
  expect(find.byType(NotificationSettingsScreen), findsOneWidget);
}

void main() {
  testWidgets(
    'convite na aba Hoje: Sim pede permissão e some; Agora não desliga e some',
    (t) async {
      await open(t, granted: false);
      expect(find.text('Receber o versículo do dia às 7h?'), findsOneWidget);
      expect(notifier.permissionRequests, 0);
      await t.tap(find.text('Sim'));
      await flush(t);
      expect(notifier.permissionRequests, 1);
      expect(find.text('Receber o versículo do dia às 7h?'), findsNothing);
      // Com a permissão dada, os versículos foram agendados.
      expect(notifier.inChannel(NotifChannel.verse), hasLength(30));
    },
  );

  testWidgets('convite: Agora não desliga o versículo e não volta', (t) async {
    await open(t, granted: false);
    await t.tap(find.text('Agora não'));
    await flush(t);
    expect(find.text('Receber o versículo do dia às 7h?'), findsNothing);
    expect(notifier.permissionRequests, 0);
    await openSettings(t);
    final s = t.widget<SwitchListTile>(find.byType(SwitchListTile).first);
    expect(s.value, isFalse);
  });

  testWidgets('convite não aparece se já respondido', (t) async {
    await open(t, granted: false, prefs: {'notif.asked': true});
    expect(find.text('Receber o versículo do dia às 7h?'), findsNothing);
  });

  testWidgets('tela Notificações: mudar o horário para 06:30 reagenda', (
    t,
  ) async {
    await open(t);
    await openSettings(t);
    expect(find.text('Às 07:00'), findsOneWidget);
    expect(find.text('Às 20:00'), findsOneWidget);
    await t.tap(find.text('Às 07:00'));
    await t.pumpAndSettle();
    // Teclado do relógio: digitar a hora.
    await t.tap(find.byIcon(Icons.keyboard_outlined));
    await t.pumpAndSettle();
    final fields = find.byType(TextField);
    await t.enterText(fields.at(0), '06');
    await t.enterText(fields.at(1), '30');
    await t.tap(find.text('OK'));
    await flush(t);
    expect(find.text('Às 06:30'), findsOneWidget);
    final first = notifier.inChannel(NotifChannel.verse).first;
    expect((first.at.hour, first.at.minute), (6, 30));
  });

  testWidgets('permissão negada mostra o aviso com Abrir ajustes', (t) async {
    await open(
      t,
      granted: false,
      grantOnRequest: false,
      prefs: {'notif.asked': true},
    );
    await openSettings(t);
    expect(
      find.text('As notificações estão bloqueadas neste celular'),
      findsOneWidget,
    );
    expect(find.text('Abrir ajustes'), findsOneWidget);
    expect(notifier.scheduled, isEmpty);
  });

  testWidgets('toque numa notificação do devocional abre /hoje/devocional', (
    t,
  ) async {
    await open(t);
    notifier.tap('/hoje/devocional');
    await flush(t);
    expect(find.byType(DevotionalScreen), findsOneWidget);
  });

  testWidgets('app aberto por uma notificação vai para a tela dela', (t) async {
    notifier = FakeNotifier()..launch = '/hoje/devocional';
    await pumpUserApp(
      t,
      notifier: notifier,
      clock: FixedClock(DateTime(2026, 12, 25, 9)),
      repo: FakeBibleRepository(versesPerChapter: 3),
    );
    await flush(t);
    expect(find.byType(DevotionalScreen), findsOneWidget);
  });
}
