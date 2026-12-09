import 'package:flutter/material.dart';

import '../../features/appearance/appearance_settings.dart';
import 'sarca_colors.dart';

const kBodyFont = 'Atkinson';
const kTitleFont = 'Bricolage';

TextTheme _textTheme(TextTheme base) {
  TextStyle? title(TextStyle? s, double weight) => s?.copyWith(
    fontFamily: kTitleFont,
    fontVariations: [FontVariation.weight(weight)],
  );
  final body = base.apply(fontFamily: kBodyFont);
  return body.copyWith(
    displayLarge: title(body.displayLarge, 800),
    displayMedium: title(body.displayMedium, 800),
    displaySmall: title(body.displaySmall, 800),
    headlineLarge: title(body.headlineLarge, 700),
    headlineMedium: title(body.headlineMedium, 700),
    headlineSmall: title(body.headlineSmall, 700),
    titleLarge: title(body.titleLarge, 700),
    titleMedium: title(body.titleMedium, 600),
    // Público 40+: nada de letra miúda em subtítulos, rótulos e avisos.
    titleSmall: body.titleSmall?.copyWith(fontSize: 16),
    bodyMedium: body.bodyMedium?.copyWith(fontSize: 16),
    bodySmall: body.bodySmall?.copyWith(fontSize: 15),
    labelMedium: body.labelMedium?.copyWith(fontSize: 14),
    labelSmall: body.labelSmall?.copyWith(fontSize: 13),
  );
}

/// Devolve [t] com as letras pequenas no tamanho padrão do Material.
/// Para janelas prontas do Flutter de altura fixa (o relógio de escolher
/// horário), que estouram com as letras maiores do Sarça.
ThemeData withDefaultSmallText(ThemeData t) {
  final x = t.textTheme;
  return t.copyWith(
    textTheme: x.copyWith(
      titleSmall: x.titleSmall?.copyWith(fontSize: 14),
      bodyMedium: x.bodyMedium?.copyWith(fontSize: 14),
      bodySmall: x.bodySmall?.copyWith(fontSize: 12),
      labelMedium: x.labelMedium?.copyWith(fontSize: 12),
      labelSmall: x.labelSmall?.copyWith(fontSize: 11),
    ),
  );
}

/// Sem clique nem vibração em nenhum controle: o app é usado dentro da igreja.
const _silent = ButtonStyle(enableFeedback: false);

ThemeData _theme(ColorScheme scheme) {
  final base = ThemeData(colorScheme: scheme, useMaterial3: true);
  final text = _textTheme(base.textTheme);
  return base.copyWith(
    // Barra de baixo: rótulos com a cor do texto (nada de cinza fraco) e o
    // item atual em negrito.
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surfaceContainer,
      indicatorColor: scheme.primaryContainer,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => text.labelMedium?.copyWith(
          color: scheme.onSurface,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? scheme.onPrimaryContainer
              : scheme.onSurface,
        ),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: scheme.primary,
      linearTrackColor: scheme.surfaceContainerHighest,
    ),
    cardTheme: CardThemeData(
      color: scheme.surfaceContainerLow,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    textTheme: text,
    scaffoldBackgroundColor: scheme.surface,
    splashFactory: NoSplash.splashFactory,
    tooltipTheme: const TooltipThemeData(enableFeedback: false),
    listTileTheme: const ListTileThemeData(enableFeedback: false),
    popupMenuTheme: const PopupMenuThemeData(enableFeedback: false),
    iconButtonTheme: const IconButtonThemeData(style: _silent),
    filledButtonTheme: const FilledButtonThemeData(style: _silent),
    outlinedButtonTheme: const OutlinedButtonThemeData(style: _silent),
    textButtonTheme: const TextButtonThemeData(style: _silent),
    elevatedButtonTheme: const ElevatedButtonThemeData(style: _silent),
  );
}

/// Tema de outra cor (Apoiador): tudo sai da cor base, com contraste AA.
ThemeData _accentTheme(Color seed, Brightness b) =>
    _theme(ColorScheme.fromSeed(seedColor: seed, brightness: b));

ThemeData sarcaLightTheme({AppAccent accent = AppAccent.sarca}) =>
    switch (kAccentSeeds[accent]) {
      final seed? => _accentTheme(seed, Brightness.light),
      null => _sarcaLight(),
    };

ThemeData sarcaDarkTheme({AppAccent accent = AppAccent.sarca}) =>
    switch (kAccentSeeds[accent]) {
      final seed? => _accentTheme(seed, Brightness.dark),
      null => _sarcaDark(),
    };

ThemeData _sarcaLight() => _theme(
  ColorScheme.fromSeed(
    seedColor: SarcaColors.brasa,
    brightness: Brightness.light,
  ).copyWith(
    primary: SarcaColors.brasaEscura,
    onPrimary: Colors.white,
    secondary: SarcaColors.brasa,
    onSecondary: SarcaColors.vinho,
    tertiary: SarcaColors.chama,
    onTertiary: SarcaColors.vinho,
    surface: SarcaColors.cinzaClara,
    onSurface: SarcaColors.vinho,
    onSurfaceVariant: SarcaColors.terra,
    outline: const Color(0xFF8A6A5E),
    outlineVariant: const Color(0xFFD9C0AF),
    // Tons de areia (não salmão) para cartões, botões da grade e barras.
    surfaceContainerLowest: const Color(0xFFFFF8F2),
    surfaceContainerLow: const Color(0xFFF8E7D9),
    surfaceContainer: const Color(0xFFF4E1D1),
    surfaceContainerHigh: const Color(0xFFEFD9C6),
    surfaceContainerHighest: const Color(0xFFE9D0BB),
    primaryContainer: const Color(0xFFFFD9C2),
    onPrimaryContainer: SarcaColors.vinho,
    secondaryContainer: const Color(0xFFFFE3B0),
    onSecondaryContainer: SarcaColors.vinho,
  ),
);

ThemeData _sarcaDark() => _theme(
  ColorScheme.fromSeed(
    seedColor: SarcaColors.brasa,
    brightness: Brightness.dark,
  ).copyWith(
    primary: SarcaColors.chama,
    onPrimary: SarcaColors.vinho,
    secondary: SarcaColors.brasa,
    onSecondary: SarcaColors.vinho,
    tertiary: SarcaColors.chama,
    onTertiary: SarcaColors.vinho,
    surface: SarcaColors.vinho,
    onSurface: SarcaColors.cinzaClara,
    onSurfaceVariant: const Color(0xFFE8CFC4),
    outline: const Color(0xFFA88A80),
    outlineVariant: const Color(0xFF5A3036),
    surfaceContainerLowest: const Color(0xFF220A0E),
    surfaceContainerLow: const Color(0xFF34161B),
    surfaceContainer: const Color(0xFF3A1A20),
    surfaceContainerHigh: const Color(0xFF452026),
    surfaceContainerHighest: const Color(0xFF50272D),
    primaryContainer: const Color(0xFF7A2E14),
    onPrimaryContainer: SarcaColors.chama,
    secondaryContainer: const Color(0xFF6B4A12),
    onSecondaryContainer: SarcaColors.chama,
  ),
);
