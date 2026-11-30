import 'dart:ui' show FontVariation;

import 'package:flutter/material.dart';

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
  );
}

ThemeData _theme(ColorScheme scheme) {
  final base = ThemeData(colorScheme: scheme, useMaterial3: true);
  return base.copyWith(
    textTheme: _textTheme(base.textTheme),
    scaffoldBackgroundColor: scheme.surface,
    splashFactory: NoSplash.splashFactory,
  );
}

ThemeData sarcaLightTheme() => _theme(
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
      ),
    );

ThemeData sarcaDarkTheme() => _theme(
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
      ),
    );
