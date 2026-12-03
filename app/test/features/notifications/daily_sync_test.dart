import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/clock.dart';
import 'package:sarca/data/user/user_data_repository.dart';
import 'package:sarca/features/notifications/daily_sync.dart';
import 'package:sarca/features/notifications/notifier_port.dart';
import 'package:sarca/features/settings/reader_settings.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../helpers/app_harness.dart';
import '../../helpers/fake_bible_repository.dart';
import '../../helpers/fake_notifier.dart';
import '../../helpers/fixed_clock.dart';

late FakeNotifier notifier;

/// 25/12/2026 às 9h em São Paulo.
Future<ProviderContainer> container({
  Map<String, Object> prefs = const {},
  bool granted = true,
}) async {
  notifier = FakeNotifier(granted: granted);
  final c = ProviderContainer(
    overrides: [
      ...await testOverrides(
        prefs: prefs,
        notifier: notifier,
        // Lc 2:14 e Is 49:16 precisam de capítulos com mais de 16 versículos.
        repo: FakeBibleRepository(versesPerChapter: 20),
      ),
      clockProvider.overrideWithValue(FixedClock(DateTime(2026, 12, 25, 9))),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  setUpAll(tzdata.initializeTimeZones);
  setUp(() => tz.setLocalLocation(tz.getLocation('America/Sao_Paulo')));
  tearDown(() => tz.setLocalLocation(tz.UTC));

  test(
    'DailySync agenda 30 versículos com o texto de cada dia e a sigla',
    () async {
      final c = await container();
      await c.read(dailySyncProvider).run();
      final verses = notifier.inChannel(NotifChannel.verse);
      expect(verses, hasLength(30));
      expect(notifier.inChannel(NotifChannel.devotional), isEmpty);
      // Hoje às 9h: o das 7h já passou, começa amanhã (26/12, Lc 2:14).
      final first = verses.first;
      expect(first.id, 1000);
      expect((first.at.month, first.at.day, first.at.hour), (12, 26, 7));
      expect(first.title, 'Versículo do dia');
      expect(first.body, 'Lucas 2:14 blivre — Lucas 2:14 (BLIVRE)');
      expect(first.route, '/hoje');
      // 23/01 é Is 49:16.
      final jan23 = verses.firstWhere((s) => s.at.month == 1 && s.at.day == 23);
      expect(jan23.body, 'Isaías 49:16 blivre — Isaías 49:16 (BLIVRE)');
    },
  );

  test('DailySync com lembrete do devocional: 30 lembretes; o de hoje some se '
      'já foi lido', () async {
    final c = await container(
      prefs: {'notif.devotionalOn': true, 'notif.devotionalMinutes': 20 * 60},
    );
    await c.read(dailySyncProvider).run();
    var devs = notifier.inChannel(NotifChannel.devotional);
    expect(devs, hasLength(30));
    expect(devs.first.id, 2000);
    expect((devs.first.at.day, devs.first.at.hour), (25, 20));
    expect(devs.first.title, 'Devocional de hoje');
    expect(devs.first.body, 'Hoje nasceu o Salvador');
    expect(devs.first.route, '/hoje/devocional');
    // Cada lembrete leva o título do devocional do seu dia.
    final jan2 = devs.firstWhere((s) => s.at.month == 1 && s.at.day == 2);
    expect(jan2.body, isNotEmpty);
    expect(jan2.body, isNot('Seu momento com Deus hoje'));

    final repo = await c.read(userDataRepositoryProvider.future);
    await repo.markDevotionalRead('2026-12-25');
    await c.read(dailySyncProvider).run();
    devs = notifier.inChannel(NotifChannel.devotional);
    expect(devs, hasLength(29));
    expect(devs.first.at.day, 26);
  });

  test('DailySync sem permissão não agenda nada; versículo desligado não '
      'agenda versículo', () async {
    var c = await container(granted: false);
    await c.read(dailySyncProvider).run();
    expect(notifier.scheduled, isEmpty);

    c = await container(
      prefs: {'notif.verseOn': false, 'notif.devotionalOn': true},
    );
    await c.read(dailySyncProvider).run();
    expect(notifier.inChannel(NotifChannel.verse), isEmpty);
    expect(notifier.inChannel(NotifChannel.devotional), hasLength(30));
  });

  test(
    'voltou de viagem com outro fuso: reagenda às 7h do fuso novo',
    () async {
      var zone = 'America/Sao_Paulo';
      notifier = FakeNotifier();
      final c = ProviderContainer(
        overrides: [
          ...await testOverrides(
            notifier: notifier,
            timezone: () async => zone,
            repo: FakeBibleRepository(versesPerChapter: 20),
          ),
          clockProvider.overrideWithValue(
            FixedClock(DateTime(2026, 12, 25, 9)),
          ),
        ],
      );
      addTearDown(c.dispose);
      // Mesmo fuso: nada a refazer.
      await c.read(dailySyncProvider).checkTimezone();
      expect(notifier.scheduled, isEmpty);

      zone = 'Europe/Lisbon';
      await c.read(dailySyncProvider).checkTimezone();
      expect(tz.local.name, 'Europe/Lisbon');
      final first = notifier.inChannel(NotifChannel.verse).first;
      expect(first.at.location.name, 'Europe/Lisbon');
      expect((first.at.day, first.at.hour, first.at.minute), (26, 7, 0));
    },
  );

  test(
    'DailySync reagenda ao trocar a tradução (texto passa a ser da NBV)',
    () async {
      final c = await container();
      await c.read(dailySyncProvider).run();
      expect(
        notifier.inChannel(NotifChannel.verse).first.body,
        endsWith('(BLIVRE)'),
      );
      c.read(readerSettingsProvider.notifier).setTranslation('nbv');
      await c.read(dailySyncProvider).run();
      expect(
        notifier.inChannel(NotifChannel.verse).first.body,
        'Lucas 2:14 nbv — Lucas 2:14 (NBV)',
      );
    },
  );
}
