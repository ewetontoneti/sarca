import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/reader_settings.dart';

/// Id da notificação do lembrete de oração: 9002 + i (próximos 30 dias).
const kPrayerReminderNotifId = 9002;

/// Lembrete diário para orar (padrão desligado, 21:00).
class PrayerReminder {
  const PrayerReminder({this.enabled = false, this.hour = 21, this.minute = 0});
  final bool enabled;
  final int hour;
  final int minute;

  int get minutes => hour * 60 + minute;
}

abstract final class _Keys {
  static const enabled = 'prayer.reminder.enabled';
  static const hour = 'prayer.reminder.hour';
  static const minute = 'prayer.reminder.minute';
}

class PrayerReminderNotifier extends Notifier<PrayerReminder> {
  @override
  PrayerReminder build() {
    final p = ref.watch(sharedPreferencesProvider);
    const d = PrayerReminder();
    final on = p.get(_Keys.enabled);
    final h = p.get(_Keys.hour);
    final m = p.get(_Keys.minute);
    return PrayerReminder(
      enabled: on is bool ? on : d.enabled,
      hour: h is int && h >= 0 && h < 24 ? h : d.hour,
      minute: m is int && m >= 0 && m < 60 ? m : d.minute,
    );
  }

  void _save(PrayerReminder r) {
    state = r;
    ref.read(sharedPreferencesProvider)
      ..setBool(_Keys.enabled, r.enabled)
      ..setInt(_Keys.hour, r.hour)
      ..setInt(_Keys.minute, r.minute);
  }

  void setEnabled(bool on) => _save(
    PrayerReminder(enabled: on, hour: state.hour, minute: state.minute),
  );

  void setTime(int hour, int minute) =>
      _save(PrayerReminder(enabled: state.enabled, hour: hour, minute: minute));
}

final prayerReminderProvider =
    NotifierProvider<PrayerReminderNotifier, PrayerReminder>(
      PrayerReminderNotifier.new,
    );
