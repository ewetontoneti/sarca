import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/clock.dart';
import 'package:sarca/core/router.dart';
import 'package:sarca/data/prayer/prayer_database.dart';
import 'package:sarca/features/notifications/daily_sync.dart';
import 'package:sarca/features/notifications/notifier_port.dart';
import 'package:sarca/features/prayer/prayer_settings.dart';
import 'package:sarca/features/supporter/supporter.dart';
import 'package:sarca/features/supporter/supporter_providers.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../helpers/app_harness.dart';
import '../../helpers/fake_billing.dart';
import '../../helpers/fake_notifier.dart';
import '../../helpers/fixed_clock.dart';
import '../../helpers/user_app.dart';

FakeBilling supporter() => FakeBilling(
  current: Supporter(active: true, expiresAt: DateTime.utc(2099)),
);

ProviderContainer containerOf(WidgetTester t) =>
    ProviderScope.containerOf(t.element(find.byType(Scaffold).first));

/// Aba Eu → "Diário de oração".
Future<void> tapJournal(WidgetTester t) async {
  await t.tap(find.text('Eu'));
  await t.pumpAndSettle();
  final item = find.text('Diário de oração');
  await t.scrollUntilVisible(
    item,
    200,
    scrollable: find.byType(Scrollable).last,
  );
  // No fim da lista o item fica atrás da barra de abas: traz para o topo.
  await t.ensureVisible(item);
  await t.pumpAndSettle();
  await tapAndFlush(t, item);
}

Future<void> openJournal(WidgetTester t) async {
  containerOf(t).read(routerProvider).go('/eu/oracao');
  await t.pumpAndSettle();
}

void main() {
  testWidgets('sem Apoiador e sem pedidos: abre a oferta do diário', (t) async {
    await pumpUserApp(t, billing: FakeBilling());
    await tapJournal(t);
    expect(find.text('Seja Apoiador'), findsOneWidget);
    expect(find.text('Orando'), findsNothing);
  });

  testWidgets('Apoiador: novo pedido, título obrigatório, Deus respondeu', (
    t,
  ) async {
    await pumpUserApp(t, billing: supporter());
    await openJournal(t);
    expect(find.text('Orando'), findsOneWidget);
    expect(find.text('Respondidos'), findsOneWidget);

    await tapAndFlush(t, find.text('Novo pedido'));
    await tapAndFlush(t, find.text('Salvar'));
    expect(find.text('Escreva o pedido.'), findsOneWidget);
    await t.enterText(find.widgetWithText(TextField, 'Pedido'), 'Saúde da mãe');
    await tapAndFlush(t, find.text('Salvar'));
    expect(find.text('Saúde da mãe'), findsOneWidget);
    final db = await containerOf(t).read(prayerDatabaseProvider.future);
    expect(await db.select(db.prayerRequests).get(), hasLength(1));

    await tapAndFlush(t, find.text('Saúde da mãe'));
    await tapAndFlush(t, find.text('Deus respondeu ✅'));
    await t.enterText(
      find.widgetWithText(TextField, 'Como Deus respondeu? (opcional)'),
      'Exame limpo',
    );
    await tapAndFlush(t, find.text('Salvar').last);
    // Saiu de "Orando" e foi para "Respondidos" com a data e a nota.
    expect(find.text('Saúde da mãe'), findsNothing);
    await tapAndFlush(t, find.text('Respondidos'));
    expect(find.text('Saúde da mãe'), findsOneWidget);
    expect(find.textContaining('Respondido em 01/12/2026'), findsOneWidget);
    expect(find.textContaining('Exame limpo'), findsOneWidget);
  });

  testWidgets('"Deus respondeu" guarda também o texto mudado', (t) async {
    await pumpUserApp(
      t,
      billing: supporter(),
      seedPrayers: (r) => r.addPrayer('Emprego', ''),
    );
    await openJournal(t);
    await tapAndFlush(t, find.text('Emprego'));
    await t.enterText(
      find.widgetWithText(TextField, 'Emprego'),
      'Emprego novo',
    );
    await tapAndFlush(t, find.text('Deus respondeu ✅'));
    await tapAndFlush(t, find.text('Salvar').last);
    final db = await containerOf(t).read(prayerDatabaseProvider.future);
    final row = (await db.select(db.prayerRequests).get()).single;
    expect(row.title, 'Emprego novo');
    expect(row.answeredAt, isNotNull);
  });

  testWidgets('assinatura venceu: lista só para ler, nada apagado', (t) async {
    await pumpUserApp(
      t,
      billing: FakeBilling(),
      seedPrayers: (r) async {
        await r.addPrayer('Emprego', '');
        final id = await r.addPrayer('Viagem', '');
        await r.markAnswered(id, null);
      },
    );
    await tapJournal(t);
    expect(find.text('Emprego'), findsOneWidget);
    expect(
      find.text(
        'Seus pedidos estão guardados. Volte a ser Apoiador para editar.',
      ),
      findsOneWidget,
    );
    expect(find.text('Novo pedido'), findsNothing);
    // Tocar no pedido não abre o editor.
    await tapAndFlush(t, find.text('Emprego'));
    expect(find.text('Deus respondeu ✅'), findsNothing);
    final db = await containerOf(t).read(prayerDatabaseProvider.future);
    expect(await db.select(db.prayerRequests).get(), hasLength(2));

    await tapAndFlush(t, find.text('Voltar a ser Apoiador'));
    expect(find.text('Seja Apoiador'), findsOneWidget);
  });

  testWidgets('editor por link direto sem Apoiador vai para a oferta', (
    t,
  ) async {
    await pumpUserApp(t, billing: FakeBilling());
    containerOf(t).read(routerProvider).go('/eu/oracao/novo');
    await t.pumpAndSettle();
    expect(find.text('Seja Apoiador'), findsOneWidget);
  });

  testWidgets('ligar o lembrete pela tela do diário', (t) async {
    await pumpUserApp(t, billing: supporter());
    await openJournal(t);
    await tapAndFlush(t, find.byTooltip('Lembrete para orar'));
    await tapAndFlush(
      t,
      find.widgetWithText(SwitchListTile, 'Lembrete para orar'),
    );
    final r = containerOf(t).read(prayerReminderProvider);
    expect(r.enabled, isTrue);
    expect((r.hour, r.minute), (21, 0));
  });

  group('lembrete no DailySync', () {
    late FakeNotifier notifier;

    setUpAll(tzdata.initializeTimeZones);
    setUp(() => tz.setLocalLocation(tz.getLocation('America/Sao_Paulo')));
    tearDown(() => tz.setLocalLocation(tz.UTC));

    Future<ProviderContainer> container(
      FakeBilling billing, {
      Map<String, Object> prefs = const {'prayer.reminder.enabled': true},
    }) async {
      notifier = FakeNotifier();
      final c = ProviderContainer(
        overrides: [
          ...await testOverrides(
            prefs: prefs,
            notifier: notifier,
            billing: billing,
          ),
          clockProvider.overrideWithValue(
            FixedClock(DateTime(2026, 12, 25, 9)),
          ),
        ],
      );
      addTearDown(c.dispose);
      await c.read(supporterProvider.notifier).refresh();
      return c;
    }

    test('ligado às 21:00: agenda sem mostrar nenhum pedido', () async {
      final c = await container(supporter());
      await c.read(dailySyncProvider).run();
      final list = notifier.inChannel(NotifChannel.prayer);
      expect(list, hasLength(30));
      final first = list.first;
      expect(first.id, kPrayerReminderNotifId);
      expect((first.at.day, first.at.hour, first.at.minute), (25, 21, 0));
      expect(first.title, 'Hora de orar');
      expect(first.body, 'Seus pedidos estão no diário de oração.');
      expect(first.route, '/eu/oracao');
    });

    test('desligado: nada agendado', () async {
      final c = await container(supporter(), prefs: const {});
      await c.read(dailySyncProvider).run();
      expect(notifier.inChannel(NotifChannel.prayer), isEmpty);
    });

    test('sem Apoiador: cancela o lembrete', () async {
      final c = await container(FakeBilling());
      notifier.scheduled[kPrayerReminderNotifId] = (
        id: kPrayerReminderNotifId,
        at: tz.TZDateTime(tz.local, 2026, 12, 25, 21),
        channel: NotifChannel.prayer,
        title: 'Hora de orar',
        body: '',
        route: '/eu/oracao',
      );
      await c.read(dailySyncProvider).run();
      expect(notifier.inChannel(NotifChannel.prayer), isEmpty);
    });
  });
}
