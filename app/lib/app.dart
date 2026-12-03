import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import 'core/clock.dart';
import 'core/current_day.dart';
import 'core/router.dart';
import 'core/theme/sarca_theme.dart';
import 'features/appearance/appearance_settings.dart';
import 'features/notifications/daily_sync.dart';
import 'features/notifications/notification_settings.dart';
import 'features/notifications/notifier_port.dart';
import 'features/prayer/prayer_settings.dart';
import 'features/settings/reader_settings.dart';
import 'features/supporter/supporter.dart';
import 'features/supporter/supporter_providers.dart';
import 'features/supporter/trial_reminder.dart';
import 'features/widget/home_widget_port.dart';
import 'l10n/app_localizations.dart';

class SarcaApp extends ConsumerStatefulWidget {
  const SarcaApp({super.key});

  @override
  ConsumerState<SarcaApp> createState() => _SarcaAppState();
}

class _SarcaAppState extends ConsumerState<SarcaApp> {
  // Ao voltar do segundo plano: confere se o dia virou, se o fuso mudou
  // (viagem) e se a pessoa liberou ou bloqueou as notificações.
  late final _lifecycle = AppLifecycleListener(
    onResume: () {
      ref.read(currentDayProvider.notifier).refresh();
      ref.invalidate(notificationPermissionProvider);
      unawaited(ref.read(dailySyncProvider).checkTimezone());
    },
  );
  StreamSubscription<String>? _taps;
  StreamSubscription<void>? _widgetTaps;

  @override
  void initState() {
    super.initState();
    _lifecycle;
    // Reagenda as notificações quando muda o dia, a tradução, os ajustes
    // ou a permissão.
    void sync() => unawaited(ref.read(dailySyncProvider).run());
    ref
      ..listenManual(currentDayProvider, (_, _) => sync())
      ..listenManual(
        readerSettingsProvider.select((s) => s.translationId),
        (_, _) => sync(),
      )
      ..listenManual(notificationSettingsProvider, (_, _) => sync())
      ..listenManual(prayerReminderProvider, (_, _) => sync())
      ..listenManual(effectiveAppearanceProvider, (_, _) => sync())
      ..listenManual(isSupporterProvider, (a, b) {
        if (a != b) sync();
      })
      ..listenManual(notificationPermissionProvider, (a, b) {
        if (a?.value != b.value) sync();
      });
    sync();
    // Aviso do fim do teste grátis acompanha a situação do Apoiador.
    void trial(Supporter s) => unawaited(
      syncTrialReminder(
        ref.read(notifierProvider),
        s,
        tz.TZDateTime.from(ref.read(clockProvider).now(), tz.local),
      ),
    );
    ref.listenManual(supporterProvider, (_, s) => trial(s));
    trial(ref.read(supporterProvider));
    // Toque numa notificação abre a tela dela.
    final port = ref.read(notifierProvider);
    _taps = port.taps.listen(_open);
    unawaited(
      port.launchRoute().then((r) {
        if (r != null) _open(r);
      }),
    );
    // Toque no widget da tela inicial abre a aba Hoje.
    final widget = ref.read(homeWidgetProvider);
    _widgetTaps = widget.opened.listen((_) => _open('/hoje'));
    unawaited(
      widget.launchedFromWidget().then((yes) {
        if (yes) _open('/hoje');
      }),
    );
  }

  void _open(String route) {
    if (mounted) ref.read(routerProvider).go(route);
  }

  @override
  void dispose() {
    _taps?.cancel();
    _widgetTaps?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = ref.watch(
      effectiveAppearanceProvider.select((a) => a.accent),
    );
    return MaterialApp.router(
      onGenerateTitle: (c) => AppLocalizations.of(c).appTitle,
      debugShowCheckedModeBanner: false,
      locale: const Locale('pt'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: sarcaLightTheme(accent: accent),
      darkTheme: sarcaDarkTheme(accent: accent),
      themeMode: ThemeMode.system,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
