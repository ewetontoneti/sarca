import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/features/listen/system_settings.dart';

void main() {
  test(
    'no iPhone "Abrir ajustes" abre a página do Sarça nos Ajustes',
    () async {
      final abertos = <Uri>[];
      final s = ChannelSystemSettings(
        openUrl: (u) async {
          abertos.add(u);
          return true;
        },
      );
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        await s.openNotificationSettings();
        await s.openTtsSettings();
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
      expect(abertos, [Uri.parse('app-settings:'), Uri.parse('app-settings:')]);
    },
  );
}
