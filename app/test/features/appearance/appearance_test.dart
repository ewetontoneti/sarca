import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/router.dart';
import 'package:sarca/core/theme/sarca_theme.dart';
import 'package:sarca/features/appearance/appearance_settings.dart';
import 'package:sarca/features/settings/reader_settings.dart';
import 'package:sarca/features/supporter/supporter.dart';

import '../../helpers/fake_billing.dart';
import '../../helpers/fake_home_widget.dart';
import '../../helpers/user_app.dart';

final active = Supporter(active: true, expiresAt: DateTime.utc(2099));

double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final (hi, lo) = la > lb ? (la, lb) : (lb, la);
  return (hi + 0.05) / (lo + 0.05);
}

ProviderContainer containerOf(WidgetTester t) =>
    ProviderScope.containerOf(t.element(find.byType(Scaffold).first));

Future<void> openAppearance(WidgetTester t) async {
  containerOf(t).read(routerProvider).go('/eu/aparencia');
  await t.pumpAndSettle();
}

Future<void> tapKey(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  await t.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).last);
  await tapAndFlush(t, f);
}

void main() {
  test('padrão grátis quando não apoia; a escolha fica guardada', () {
    const chosen = Appearance(
      accent: AppAccent.oliva,
      widget: WidgetTheme.noite,
    );
    expect(effectiveAppearance(chosen, true), chosen);
    final free = effectiveAppearance(chosen, false);
    expect(free.accent, AppAccent.sarca);
    expect(free.widget, WidgetTheme.brasa);
  });

  test('cores do app com contraste AA nos dois modos', () {
    for (final a in AppAccent.values) {
      for (final theme in [
        sarcaLightTheme(accent: a),
        sarcaDarkTheme(accent: a),
      ]) {
        final s = theme.colorScheme;
        expect(contrast(s.primary, s.onPrimary), greaterThanOrEqualTo(4.5));
        expect(contrast(s.onSurface, s.surface), greaterThanOrEqualTo(4.5));
        expect(contrast(s.primary, s.surface), greaterThanOrEqualTo(3));
      }
    }
  });

  test('temas do widget com contraste AA', () {
    for (final w in WidgetTheme.values) {
      final c = widgetColors(w);
      expect(contrast(c.text, c.background), greaterThanOrEqualTo(4.5));
      expect(contrast(c.reference, c.background), greaterThanOrEqualTo(4.5));
    }
  });

  test('o widget do Android usa as mesmas cores de cada tema', () {
    final kt = File(
      'android/app/src/main/kotlin/app/sarca/biblia/VerseWidgetProvider.kt',
    ).readAsStringSync();
    String hex(Color c) =>
        '0x${c.toARGB32().toRadixString(16).toUpperCase().padLeft(8, '0')}';
    for (final w in WidgetTheme.values) {
      final c = widgetColors(w);
      final line = kt
          .split('\n')
          .firstWhere(
            (l) => w == WidgetTheme.brasa
                ? l.contains('else ->')
                : l.contains('"${w.name}" ->'),
          );
      expect(line, contains(hex(c.text)), reason: w.name);
      expect(line, contains(hex(c.reference)), reason: w.name);
      final bg = w == WidgetTheme.brasa
          ? 'verse_widget_bg.xml'
          : 'verse_widget_bg_${w.name}.xml';
      final xml = File(
        'android/app/src/main/res/drawable/$bg',
      ).readAsStringSync();
      expect(
        xml,
        contains(hex(c.background).substring(4)),
        reason: '${w.name}: cor do fundo',
      );
    }
  });

  testWidgets('Apoiador escolhe Oliva: a cor do app muda', (t) async {
    await pumpUserApp(t, billing: FakeBilling(current: active));
    await openAppearance(t);
    final before = Theme.of(t.element(find.byType(Scaffold).last));
    expect(before.colorScheme.primary, sarcaLightTheme().colorScheme.primary);
    await tapKey(t, 'accent-oliva');
    final after = Theme.of(t.element(find.byType(Scaffold).last));
    expect(
      after.colorScheme.primary,
      sarcaLightTheme(accent: AppAccent.oliva).colorScheme.primary,
    );
    expect(
      containerOf(
        t,
      ).read(sharedPreferencesProvider).getString('appearance.accent'),
      'oliva',
    );
  });

  testWidgets('tema do widget: Noite vai para o widget', (t) async {
    final widget = FakeHomeWidget();
    await pumpUserApp(
      t,
      billing: FakeBilling(current: active),
      homeWidget: widget,
    );
    await openAppearance(t);
    final before = widget.refreshes;
    await tapKey(t, 'widget-noite');
    await t.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
    await t.pumpAndSettle();
    expect(widget.data['widget_theme'], 'noite');
    expect(widget.refreshes, greaterThan(before));
  });

  testWidgets('sem Apoiador: widget no padrão Brasa', (t) async {
    final widget = FakeHomeWidget();
    await pumpUserApp(
      t,
      billing: FakeBilling(),
      homeWidget: widget,
      prefs: {'appearance.widget': 'noite', 'appearance.accent': 'oliva'},
    );
    await t.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
    await t.pumpAndSettle();
    expect(widget.data['widget_theme'], 'brasa');
    final theme = Theme.of(t.element(find.byType(Scaffold).first));
    expect(theme.colorScheme.primary, sarcaLightTheme().colorScheme.primary);
  });

  testWidgets('assinatura vence e volta: a escolha volta sozinha', (t) async {
    final billing = FakeBilling(current: active);
    await pumpUserApp(
      t,
      billing: billing,
      prefs: {'appearance.accent': 'oliva'},
    );
    Color primary() =>
        Theme.of(t.element(find.byType(Scaffold).first)).colorScheme.primary;
    final oliva = sarcaLightTheme(accent: AppAccent.oliva).colorScheme.primary;
    expect(primary(), oliva);
    billing.emit(Supporter.none);
    await t.pumpAndSettle();
    expect(primary(), sarcaLightTheme().colorScheme.primary);
    expect(
      containerOf(
        t,
      ).read(sharedPreferencesProvider).getString('appearance.accent'),
      'oliva',
    );
    billing.emit(active);
    await t.pumpAndSettle();
    expect(primary(), oliva);
  });

  testWidgets('Aparência sem Apoiador: cadeados, padrão marcado, portão', (
    t,
  ) async {
    await pumpUserApp(t, billing: FakeBilling());
    await openAppearance(t);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('accent-sarca')),
        matching: find.byIcon(Icons.check_circle),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('accent-oliva')),
        matching: find.byIcon(Icons.lock_outline),
      ),
      findsOneWidget,
    );
    await tapKey(t, 'accent-oliva');
    expect(find.text('Seja Apoiador'), findsOneWidget);
  });
}
