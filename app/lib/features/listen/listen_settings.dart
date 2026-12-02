import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/reader_settings.dart';

const kListenSpeeds = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

class ListenSettings {
  const ListenSettings({this.speed = 1.0, this.voiceName});
  final double speed;
  final String? voiceName;
}

abstract final class _Keys {
  static const speed = 'listen.speed';
  static const voice = 'listen.voice';
}

/// A velocidade da lista mais próxima de [v].
double nearestSpeed(double v) =>
    kListenSpeeds.reduce((a, b) => (b - v).abs() < (a - v).abs() ? b : a);

/// Velocidade e voz da leitura em voz alta (guardadas no aparelho).
class ListenSettingsNotifier extends Notifier<ListenSettings> {
  @override
  ListenSettings build() {
    final p = ref.watch(sharedPreferencesProvider);
    final speed = p.get(_Keys.speed);
    final voice = p.get(_Keys.voice);
    return ListenSettings(
      speed: speed is num ? nearestSpeed(speed.toDouble()) : 1.0,
      voiceName: voice is String ? voice : null,
    );
  }

  void setSpeed(double v) {
    final s = nearestSpeed(v);
    state = ListenSettings(speed: s, voiceName: state.voiceName);
    ref.read(sharedPreferencesProvider).setDouble(_Keys.speed, s);
  }

  void setVoice(String name) {
    state = ListenSettings(speed: state.speed, voiceName: name);
    ref.read(sharedPreferencesProvider).setString(_Keys.voice, name);
  }
}

final listenSettingsProvider =
    NotifierProvider<ListenSettingsNotifier, ListenSettings>(
      ListenSettingsNotifier.new,
    );
