import 'features/welcome/welcome_state.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import 'core/clock.dart';
import 'core/current_day.dart';
import 'core/router.dart';
import 'core/theme/sarca_theme.dart';
import 'data/user/user_data_repository.dart';
import 'features/account/account_providers.dart';
import 'features/account/protect_progress_card.dart';
import 'features/account/sync_scheduler.dart';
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
    // Indo para o segundo plano: sobe o que mudou.
    onPause: () {
      _pausedAt = ref.read(clockProvider).now();
      _cloudSync.now();
    },
    onResume: () {
      final away = _pausedAt == null
          ? Duration.zero
          : ref.read(clockProvider).now().difference(_pausedAt!);
      if (away >= const Duration(minutes: 30)) {
        ref.read(sessionCountProvider.notifier).opened();
      }
      ref.read(currentDayProvider.notifier).refresh();
      ref.invalidate(notificationPermissionProvider);
      unawaited(ref.read(dailySyncProvider).checkTimezone());
    },
  );
  StreamSubscription<String>? _taps;
  StreamSubscription<void>? _widgetTaps;
  StreamSubscription<void>? _dbChanges;
  DateTime? _pausedAt;

  // Nuvem: ao abrir, ao entrar, ao ir para o segundo plano e 3 s depois da
  // última mudança no banco. Sem conta, não faz nada.
  late final _cloudSync = SyncScheduler(
    () => ref.read(syncProvider.notifier).sync(),
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
    // Decide as boas-vindas antes de a contagem de aberturas subir.
    ref.read(welcomeDoneProvider);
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
    // Conta esta abertura (depois da montagem: não pode mudar o estado nela).
    Future.microtask(() {
      if (mounted) ref.read(sessionCountProvider.notifier).opened();
    });
    _cloudSync.now();
    ref.listenManual(cloudUserProvider, (a, b) {
      if (a?.value == null && b.value != null) _cloudSync.now();
    });
    unawaited(
      ref.read(userDatabaseProvider.future).then((db) {
        if (!mounted) return;
        _dbChanges = db.tableUpdates().listen((_) => _cloudSync.changed());
      }),
    );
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
    _dbChanges?.cancel();
    _cloudSync.dispose();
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
