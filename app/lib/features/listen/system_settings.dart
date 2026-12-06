import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Abre telas de ajustes do celular. Android: canal app.sarca/system na
/// MainActivity. iPhone: a página do Sarça nos Ajustes (a Apple não deixa
/// abrir outra).
abstract class SystemSettings {
  Future<void> openTtsSettings();
  Future<void> openNotificationSettings();
}

class ChannelSystemSettings implements SystemSettings {
  const ChannelSystemSettings({this.openUrl = launchUrl});
  static const _channel = MethodChannel('app.sarca/system');
  static final _iosSettings = Uri.parse('app-settings:');

  /// Abre um endereço (nos testes entra um falso).
  final Future<bool> Function(Uri) openUrl;

  Future<void> _call(String method) async {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      try {
        await openUrl(_iosSettings);
      } on PlatformException catch (_) {}
      return;
    }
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
