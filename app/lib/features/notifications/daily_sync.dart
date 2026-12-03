import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../core/bible/bible_ref.dart';
import '../../core/clock.dart';
import '../../core/progress/day_key.dart';
import '../../data/user/user_data_repository.dart';
import '../../l10n/app_localizations.dart';
import '../appearance/appearance_settings.dart';
import '../prayer/prayer_settings.dart';
import '../reader/reader_providers.dart';
import '../supporter/supporter_providers.dart';
import '../today/today_providers.dart';
import '../widget/home_widget_port.dart';
import 'notification_schedule.dart';
import 'notification_settings.dart';
import 'notifier_port.dart';

/// IDs: versículo 1000 + i, devocional 2000 + i (i na ordem das datas).
const kVerseNotifBase = 1000;
const kDevotionalNotifBase = 2000;

/// Nome do fuso do aparelho (ex.: 'America/Sao_Paulo').
final deviceTimezoneProvider = Provider<Future<String> Function()>(
  (ref) =>
      () async => (await FlutterTimezone.getLocalTimezone()).identifier,
);

/// Põe o fuso do aparelho como o local. Devolve true se mudou.
Future<bool> applyDeviceTimezone(Future<String> Function() lookup) async {
  try {
    final name = await lookup();
    if (name == tz.local.name) return false;
    tz.setLocalLocation(tz.getLocation(name));
    return true;
  } catch (_) {
    return false;
  }
}

/// Agenda os próximos 30 dias de notificações com o texto de cada dia.
/// Uma execução por vez; pedidos durante uma execução viram uma só a seguir.
class DailySync {
  DailySync(this._ref);
  final Ref _ref;

  Future<void> _last = Future.value();
  bool _pending = false;

  Future<void> run() {
    if (_pending) return _last;
    _pending = true;
    return _last = _last.then((_) async {
      _pending = false;
      try {
        await _run();
      } catch (e) {
        // Agendar é melhor-esforço: se o banco falhar ou o app estiver
        // fechando, tenta de novo na próxima vez (abrir o app, virar o dia).
        debugPrint('DailySync: $e');
      }
    });
  }

  /// Ao voltar do segundo plano: se o fuso mudou (viagem), reagenda.
  Future<void> checkTimezone() async {
    if (await applyDeviceTimezone(_ref.read(deviceTimezoneProvider))) {
      await run();
    }
  }

  Future<void> _run() async {
    // A hora do relógio é a hora local do aparelho (o fuso local é o dele).
    final c = _ref.read(clockProvider).now();
    // O widget da tela inicial não depende da permissão de notificação.
    try {
      await _writeWidget(c);
    } catch (e) {
      debugPrint('DailySync (widget): $e');
    }

    final port = _ref.read(notifierProvider);
    if (!await port.permissionGranted()) return;
    final settings = _ref.read(notificationSettingsProvider);
    final l = lookupAppLocalizations(const Locale('pt'));
    final now = tz.TZDateTime(
      tz.local,
      c.year,
      c.month,
      c.day,
      c.hour,
      c.minute,
      c.second,
    );
    // Cancela só as nossas (cancelAll levaria junto a notificação da
    // leitura em voz alta pausada). 30 = dias de nextOccurrences.
    for (var i = 0; i < 30; i++) {
      await port.cancel(kVerseNotifBase + i);
      await port.cancel(kDevotionalNotifBase + i);
      await port.cancel(kPrayerReminderNotifId + i);
    }

    // Lembrete de oração (extra do Apoiador). O texto nunca mostra um pedido.
    final prayer = _ref.read(prayerReminderProvider);
    if (prayer.enabled && _ref.read(isSupporterProvider)) {
      final times = nextOccurrences(now, prayer.minutes);
      for (var i = 0; i < times.length; i++) {
        await port.schedule(
          id: kPrayerReminderNotifId + i,
          at: times[i],
          channel: NotifChannel.prayer,
          title: l.prayerReminderTitle,
          body: l.prayerReminderBody,
          route: '/eu/oracao',
        );
      }
    }

    if (settings.verseOn) {
      final service = await _ref.read(verseOfDayServiceProvider.future);
      final translation = await _ref.read(currentTranslationProvider.future);
      final times = nextOccurrences(now, settings.verseMinutes);
      for (var i = 0; i < times.length; i++) {
        final v = await service.forDay(monthDayOf(times[i]), translation.id);
        await port.schedule(
          id: kVerseNotifBase + i,
          at: times[i],
          channel: NotifChannel.verse,
          title: l.verseOfDay,
          body: '${v.text} — ${format(v.ref)} (${v.translationShort})',
          route: '/hoje',
        );
      }
    }

    if (settings.devotionalOn) {
      final content = _ref.read(contentRepositoryProvider);
      final repo = await _ref.read(userDataRepositoryProvider.future);
      final today = dayKey(now);
      final readToday = await repo.watchDevotionalRead(today).first;
      final times = nextOccurrences(now, settings.devotionalMinutes);
      for (var i = 0; i < times.length; i++) {
        if (readToday && dayKey(times[i]) == today) continue;
        final d = await content.devotional(dayKey(times[i]));
        await port.schedule(
          id: kDevotionalNotifBase + i,
          at: times[i],
          channel: NotifChannel.devotional,
          title: l.devotionalOfDay,
          body: d?.title ?? l.devotionalReminderFallback,
          route: '/hoje/devocional',
        );
      }
    }
  }

  /// Grava para o widget o versículo de cada um dos próximos
  /// [kWidgetDays] dias (o Android só lê a chave do dia) e apaga os da
  /// semana que passou.
  Future<void> _writeWidget(DateTime today) async {
    final l = lookupAppLocalizations(const Locale('pt'));
    final service = await _ref.read(verseOfDayServiceProvider.future);
    final translation = await _ref.read(currentTranslationProvider.future);
    DateTime day(int i) => DateTime(today.year, today.month, today.day + i);
    final data = <String, String?>{
      kWidgetMissingKey: l.widgetMissing,
      kWidgetThemeKey: _ref.read(effectiveAppearanceProvider).widget.name,
    };
    for (var i = 1; i <= 7; i++) {
      data[widgetTextKey(day(-i))] = null;
      data[widgetRefKey(day(-i))] = null;
    }
    for (var i = 0; i < kWidgetDays; i++) {
      final v = await service.forDay(monthDayOf(day(i)), translation.id);
      data[widgetTextKey(day(i))] = v.text;
      data[widgetRefKey(day(i))] = '${format(v.ref)} · ${v.translationShort}';
    }
    final widget = _ref.read(homeWidgetProvider);
    await widget.save(data);
    await widget.refresh();
  }
}

/// Dias de versículo gravados de uma vez para o widget.
const kWidgetDays = 60;
const kWidgetMissingKey = 'vod_missing';

/// Tema do widget (nome de [WidgetTheme]); o Kotlin usa Brasa se faltar.
const kWidgetThemeKey = 'widget_theme';
String widgetTextKey(DateTime d) => 'vod_${dayKey(d)}_text';
String widgetRefKey(DateTime d) => 'vod_${dayKey(d)}_ref';

final dailySyncProvider = Provider<DailySync>(DailySync.new);
