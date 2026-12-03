import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/reader_settings.dart';
import '../supporter/supporter_providers.dart';

/// Cores do app. [sarca] é a de sempre (grátis); as outras são do Apoiador.
enum AppAccent { sarca, oliva, oceano, lavanda, grafite }

/// Cor base de cada tema do app (as demais saem dela, com contraste AA).
const kAccentSeeds = <AppAccent, Color>{
  AppAccent.oliva: Color(0xFF5E6B28),
  AppAccent.oceano: Color(0xFF1F6F8B),
  AppAccent.lavanda: Color(0xFF7B5EA7),
  AppAccent.grafite: Color(0xFF4A4F55),
};

const kAccentNames = <AppAccent, String>{
  AppAccent.sarca: 'Sarça',
  AppAccent.oliva: 'Oliva',
  AppAccent.oceano: 'Oceano',
  AppAccent.lavanda: 'Lavanda',
  AppAccent.grafite: 'Grafite',
};

/// Temas do widget da tela inicial. [brasa] é o de sempre (grátis).
enum WidgetTheme { brasa, areia, noite, oliva, ceu }

const kWidgetThemeNames = <WidgetTheme, String>{
  WidgetTheme.brasa: 'Brasa',
  WidgetTheme.areia: 'Areia',
  WidgetTheme.noite: 'Noite',
  WidgetTheme.oliva: 'Oliva',
  WidgetTheme.ceu: 'Céu',
};

typedef WidgetColors = ({Color background, Color text, Color reference});

/// Cores de cada tema do widget (as mesmas do VerseWidgetProvider.kt).
WidgetColors widgetColors(WidgetTheme w) => switch (w) {
  WidgetTheme.brasa => (
    background: const Color(0xFF2A0D12),
    text: const Color(0xFFFBEEE3),
    reference: const Color(0xFFFFD27A),
  ),
  WidgetTheme.areia => (
    background: const Color(0xFFFBEEE3),
    text: const Color(0xFF2A0D12),
    reference: const Color(0xFFB3400F),
  ),
  WidgetTheme.noite => (
    background: const Color(0xFF121212),
    text: const Color(0xFFFBEEE3),
    reference: const Color(0xFFFFD27A),
  ),
  WidgetTheme.oliva => (
    background: const Color(0xFF2F3A1C),
    text: const Color(0xFFF4F1E6),
    reference: const Color(0xFFD9E5A7),
  ),
  WidgetTheme.ceu => (
    background: const Color(0xFFE6F1F8),
    text: const Color(0xFF12344A),
    reference: const Color(0xFF1F5F86),
  ),
};

/// Aparência escolhida.
class Appearance {
  const Appearance({
    this.accent = AppAccent.sarca,
    this.widget = WidgetTheme.brasa,
  });
  final AppAccent accent;
  final WidgetTheme widget;

  @override
  bool operator ==(Object other) =>
      other is Appearance && other.accent == accent && other.widget == widget;

  @override
  int get hashCode => Object.hash(accent, widget);
}

/// O que vale agora: sem Apoiador, o padrão grátis (a escolha gravada não
/// é apagada e volta sozinha ao assinar de novo).
Appearance effectiveAppearance(Appearance chosen, bool supporter) =>
    supporter ? chosen : const Appearance();

abstract final class _Keys {
  static const accent = 'appearance.accent';
  static const widget = 'appearance.widget';
}

T _byName<T extends Enum>(List<T> values, String? name, T fallback) =>
    values.where((v) => v.name == name).firstOrNull ?? fallback;

class AppearanceNotifier extends Notifier<Appearance> {
  @override
  Appearance build() {
    final p = ref.watch(sharedPreferencesProvider);
    return Appearance(
      accent: _byName(
        AppAccent.values,
        p.getString(_Keys.accent),
        AppAccent.sarca,
      ),
      widget: _byName(
        WidgetTheme.values,
        p.getString(_Keys.widget),
        WidgetTheme.brasa,
      ),
    );
  }

  void setAccent(AppAccent a) {
    state = Appearance(accent: a, widget: state.widget);
    ref.read(sharedPreferencesProvider).setString(_Keys.accent, a.name);
  }

  void setWidget(WidgetTheme w) {
    state = Appearance(accent: state.accent, widget: w);
    ref.read(sharedPreferencesProvider).setString(_Keys.widget, w.name);
  }
}

/// A escolha gravada (mesmo sem Apoiador).
final appearanceProvider = NotifierProvider<AppearanceNotifier, Appearance>(
  AppearanceNotifier.new,
);

/// A aparência em uso agora.
final effectiveAppearanceProvider = Provider<Appearance>(
  (ref) => effectiveAppearance(
    ref.watch(appearanceProvider),
    ref.watch(isSupporterProvider),
  ),
);
