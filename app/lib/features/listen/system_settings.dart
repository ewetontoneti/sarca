import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Abre telas de ajustes do Android (canal app.sarca/system na MainActivity).
abstract class SystemSettings {
  Future<void> openTtsSettings();
  Future<void> openNotificationSettings();
}

class ChannelSystemSettings implements SystemSettings {
  const ChannelSystemSettings();
  static const _channel = MethodChannel('app.sarca/system');

  Future<void> _call(String method) async {
    try {
      await _channel.invokeMethod<void>(method);
    } on PlatformException catch (_) {
      // Sem a tela no aparelho: nada a fazer, o aviso já explicou o caminho.
    } on MissingPluginException catch (_) {}
  }

  @override
  Future<void> openTtsSettings() => _call('openTtsSettings');

  @override
  Future<void> openNotificationSettings() => _call('openNotificationSettings');
}

final systemSettingsProvider = Provider<SystemSettings>(
  (ref) => const ChannelSystemSettings(),
);
