import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/clock.dart';
import 'package:sarca/features/notifications/daily_sync.dart';
import 'package:sarca/features/settings/reader_settings.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../helpers/app_harness.dart';
import '../../helpers/fake_bible_repository.dart';
import '../../helpers/fake_home_widget.dart';
import '../../helpers/fake_notifier.dart';
import '../../helpers/fixed_clock.dart';
import '../../helpers/user_app.dart';

late FakeHomeWidget widget;

/// 25/12/2026 às 9h.
Future<ProviderContainer> container({bool granted = true}) async {
  widget = FakeHomeWidget();
  final c = ProviderContainer(
    overrides: [
      ...await testOverrides(
        notifier: FakeNotifier(granted: granted),
        homeWidget: widget,
        // Lc 2:11 precisa de capítulos com mais de 11 versículos.
        repo: FakeBibleRepository(versesPerChapter: 20),
      ),
      clockProvider.overrideWithValue(FixedClock(DateTime(2026, 12, 25, 9))),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  setUp(() => tz.setLocalLocation(tz.getLocation('America/Sao_Paulo')));
  tearDown(() => tz.setLocalLocation(tz.UTC));

  test(
    'DailySync grava 60 dias com texto e referência por extenso + sigla',
    () async {
      final c = await container();
      await c.read(dailySyncProvider).run();
      expect(widget.data['vod_2026-12-25_text'], 'Lucas 2:11 blivre');
      expect(widget.data['vod_2026-12-25_ref'], 'Lucas 2:11 · BLIVRE');
      // 23/01 é Is 49:16; o 60º dia é 22/02/2027 e o 61º não é gravado.
      expect(widget.data['vod_2027-01-23_ref'], 'Isaías 49:16 · BLIVRE');
      expect(widget.data.containsKey('vod_2027-02-22_text'), isTrue);
      expect(widget.data.containsKey('vod_2027-02-23_text'), isFalse);
      expect(
        widget.data['vod_missing'],
        'Abra o Sarça para ver o versículo '
        'de hoje',
      );
      expect(widget.refreshes, 1);
    },
  );

  test('DailySync grava o widget mesmo com as notificações negadas', () async {
    final c = await container(granted: false);
    await c.read(dailySyncProvider).run();
    expect(widget.data['vod_2026-12-25_ref'], 'Lucas 2:11 · BLIVRE');
    expect(widget.refreshes, 1);
  });

  test('trocar a tradução regrava o widget na NBV', () async {
    final c = await container();
    await c.read(dailySyncProvider).run();
    c.read(readerSettingsProvider.notifier).setTranslation('nbv');
    await c.read(dailySyncProvider).run();
    expect(widget.data['vod_2026-12-25_text'], 'Lucas 2:11 nbv');
    expect(widget.data['vod_2026-12-25_ref'], 'Lucas 2:11 · NBV');
    expect(widget.refreshes, 2);
  });

  testWidgets('toque no widget abre a aba Hoje', (t) async {
    final w = FakeHomeWidget();
    await pumpUserApp(t, homeWidget: w);
    int tab() =>
        t.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;
    await t.tap(find.text('Eu'));
    await t.pumpAndSettle();
    expect(tab(), 3);
    w.tap();
    await t.pumpAndSettle();
    expect(tab(), 0);
  });
}
