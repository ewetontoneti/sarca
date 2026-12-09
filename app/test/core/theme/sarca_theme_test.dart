import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/theme/sarca_colors.dart';
import 'package:sarca/core/theme/sarca_theme.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

void main() {
  test('paleta exata do spec', () {
    expect(SarcaColors.vinho, const Color(0xFF2A0D12));
    expect(SarcaColors.brasa, const Color(0xFFFF6A2A));
    expect(SarcaColors.chama, const Color(0xFFFFD27A));
    expect(SarcaColors.cinzaClara, const Color(0xFFFBEEE3));
  });

  test('superfícies da marca e contraste de texto ≥ 4.5', () {
    final light = sarcaLightTheme().colorScheme;
    final dark = sarcaDarkTheme().colorScheme;
    expect(light.surface, SarcaColors.cinzaClara);
    expect(dark.surface, SarcaColors.vinho);
    expect(light.brightness, Brightness.light);
    expect(dark.brightness, Brightness.dark);
    for (final s in [light, dark]) {
      expect(contrast(s.onSurface, s.surface), greaterThanOrEqualTo(4.5));
      expect(contrast(s.onPrimary, s.primary), greaterThanOrEqualTo(4.5));
    }
  });

  test('fontes: corpo Atkinson, títulos Bricolage', () {
    final tt = sarcaLightTheme().textTheme;
    expect(tt.bodyLarge!.fontFamily, 'Atkinson');
    expect(tt.titleLarge!.fontFamily, 'Bricolage');
    expect(tt.headlineMedium!.fontFamily, 'Bricolage');
  });

  test('letras pequenas têm tamanho mínimo (público 40+)', () {
    for (final t in [sarcaLightTheme(), sarcaDarkTheme()]) {
      final x = t.textTheme;
      expect(x.bodyMedium!.fontSize, 16);
      expect(x.bodySmall!.fontSize, 15);
      expect(x.labelMedium!.fontSize, 14);
      expect(x.labelSmall!.fontSize, 13);
      expect(x.titleSmall!.fontSize, 16);
    }
  });
}
