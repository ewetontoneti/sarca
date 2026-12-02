import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/reader_settings.dart';

/// Horários em minutos desde 0h.
class NotificationSettings {
  const NotificationSettings({
    this.verseOn = true,
    this.verseMinutes = 7 * 60,
    this.devotionalOn = false,
    this.devotionalMinutes = 20 * 60,
    this.asked = false,
  });

  final bool verseOn;
  final int verseMinutes;
  final bool devotionalOn;
  final int devotionalMinutes;

  /// Se o convite da aba Hoje já foi respondido.
  final bool asked;

  NotificationSettings copyWith({
    bool? verseOn,
    int? verseMinutes,
    bool? devotionalOn,
    int? devotionalMinutes,
    bool? asked,
  }) => NotificationSettings(
    verseOn: verseOn ?? this.verseOn,
    verseMinutes: verseMinutes ?? this.verseMinutes,
    devotionalOn: devotionalOn ?? this.devotionalOn,
    devotionalMinutes: devotionalMinutes ?? this.devotionalMinutes,
    asked: asked ?? this.asked,
  );
}

abstract final class _Keys {
  static const verseOn = 'notif.verseOn';
  static const verseMinutes = 'notif.verseMinutes';
  static const devotionalOn = 'notif.devotionalOn';
  static const devotionalMinutes = 'notif.devotionalMinutes';
  static const asked = 'notif.asked';
}

int? _minutes(Object? v) => v is int && v >= 0 && v < 24 * 60 ? v : null;

class NotificationSettingsNotifier extends Notifier<NotificationSettings> {
  @override
  NotificationSettings build() {
    final p = ref.watch(sharedPreferencesProvider);
    const d = NotificationSettings();
    final verseOn = p.get(_Keys.verseOn);
    final devOn = p.get(_Keys.devotionalOn);
    final asked = p.get(_Keys.asked);
    return NotificationSettings(
      verseOn: verseOn is bool ? verseOn : d.verseOn,
      verseMinutes: _minutes(p.get(_Keys.verseMinutes)) ?? d.verseMinutes,
      devotionalOn: devOn is bool ? devOn : d.devotionalOn,
      devotionalMinutes:
          _minutes(p.get(_Keys.devotionalMinutes)) ?? d.devotionalMinutes,
      asked: asked is bool ? asked : d.asked,
    );
  }

  void _save(NotificationSettings s) {
    state = s;
    ref.read(sharedPreferencesProvider)
      ..setBool(_Keys.verseOn, s.verseOn)
      ..setInt(_Keys.verseMinutes, s.verseMinutes)
      ..setBool(_Keys.devotionalOn, s.devotionalOn)
      ..setInt(_Keys.devotionalMinutes, s.devotionalMinutes)
      ..setBool(_Keys.asked, s.asked);
  }

  void setVerseOn(bool on) => _save(state.copyWith(verseOn: on, asked: true));
  void setVerseMinutes(int m) => _save(state.copyWith(verseMinutes: m));
  void setDevotionalOn(bool on) =>
      _save(state.copyWith(devotionalOn: on, asked: true));
  void setDevotionalMinutes(int m) =>
      _save(state.copyWith(devotionalMinutes: m));

  /// Resposta ao convite da aba Hoje.
  void answerInvite({required bool accepted}) =>
      _save(state.copyWith(asked: true, verseOn: accepted));
}

final notificationSettingsProvider =
    NotifierProvider<NotificationSettingsNotifier, NotificationSettings>(
      NotificationSettingsNotifier.new,
    );
