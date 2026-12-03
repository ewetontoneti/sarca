import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import 'app.dart';
import 'core/cloud_config.dart';
import 'features/listen/sarca_audio_handler.dart';
import 'features/notifications/daily_sync.dart';
import 'features/settings/reader_settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    for (final (name, file) in [
      ('Atkinson Hyperlegible', 'OFL-Atkinson.txt'),
      ('Bricolage Grotesque', 'OFL-Bricolage.txt'),
    ]) {
      final text = await rootBundle.loadString('assets/fonts/$file');
      yield LicenseEntryWithLineBreaks([name], text);
    }
  });
  final prefs = await SharedPreferences.getInstance();
  // Nuvem do Sarça (só é usada por quem entra numa conta).
  await Supabase.initialize(
    url: kSupabaseUrl,
    publishableKey: kSupabasePublishableKey,
  );
  // Fusos horários: as notificações seguem a hora local do aparelho.
  tzdata.initializeTimeZones();
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  // Voz com a tela apagada e controles na notificação de mídia.
  try {
    await initAudioService(container);
  } catch (e) {
    // Sem os controles na notificação, mas o app abre.
    debugPrint('AudioService: $e');
  }
  await applyDeviceTimezone(container.read(deviceTimezoneProvider));
  runApp(
    UncontrolledProviderScope(container: container, child: const SarcaApp()),
  );
}
