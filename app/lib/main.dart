import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import 'app.dart';
import 'core/cloud_config.dart';
import 'core/crash_reporter.dart';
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
  // Relatório de falhas só na versão da loja. Se o Firebase não iniciar,
  // o app abre normalmente, sem relatório.
  CrashReporter reporter = const NoCrashReporter();
  if (kReleaseMode) {
    try {
      await Firebase.initializeApp();
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(true);
      reporter = FirebaseCrashReporter();
      installErrorHandlers(reporter);
    } catch (e) {
      debugPrint('Firebase: $e');
    }
  }
  final prefs = await SharedPreferences.getInstance();
  // Nuvem do Sarça (só é usada por quem entra numa conta).
  await Supabase.initialize(
    url: kSupabaseUrl,
    publishableKey: kSupabasePublishableKey,
  );
  // Fusos horários: as notificações seguem a hora local do aparelho.
  tzdata.initializeTimeZones();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      crashReporterProvider.overrideWithValue(reporter),
    ],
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
