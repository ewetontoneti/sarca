import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/current_day.dart';
import 'core/router.dart';
import 'core/theme/sarca_theme.dart';
import 'l10n/app_localizations.dart';

class SarcaApp extends ConsumerStatefulWidget {
  const SarcaApp({super.key});

  @override
  ConsumerState<SarcaApp> createState() => _SarcaAppState();
}

class _SarcaAppState extends ConsumerState<SarcaApp> {
  // Ao voltar do segundo plano, confere se o dia virou.
  late final _lifecycle = AppLifecycleListener(
    onResume: () => ref.read(currentDayProvider.notifier).refresh(),
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      onGenerateTitle: (c) => AppLocalizations.of(c).appTitle,
      debugShowCheckedModeBanner: false,
      locale: const Locale('pt'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: sarcaLightTheme(),
      darkTheme: sarcaDarkTheme(),
      themeMode: ThemeMode.system,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
