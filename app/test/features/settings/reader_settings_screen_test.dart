import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/theme/reader_palette.dart';
import 'package:sarca/features/settings/reader_settings.dart';
import 'package:sarca/features/settings/reader_settings_screen.dart';
import 'package:sarca/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<ProviderContainer> pump(WidgetTester t) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(c.dispose);
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: const MaterialApp(
          locale: Locale('pt'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ReaderSettingsScreen(),
        ),
      ),
    );
    await t.pumpAndSettle();
    return c;
  }

  Color previewBg(WidgetTester t) =>
      t.widget<Container>(find.byKey(ReaderSettingsScreen.previewKey)).color!;

  testWidgets('4 fundos e prévia muda de cor', (t) async {
    final c = await pump(t);
    // 4 fundos + 6 velocidades da voz.
    expect(find.byType(ChoiceChip), findsNWidgets(10));
    for (final label in ['Claro', 'Sépia', 'Cinza-escuro', 'Preto']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(previewBg(t), readerPalette(ReaderBackground.sepia).background);
    await t.tap(find.text('Preto'));
    await t.pumpAndSettle();
    expect(previewBg(t), readerPalette(ReaderBackground.black).background);
    expect(c.read(readerSettingsProvider).background, ReaderBackground.black);
  });

  testWidgets('A+ e A− mudam o tamanho e a prévia', (t) async {
    final c = await pump(t);
    await t.tap(find.byTooltip('Aumentar letra'));
    await t.pumpAndSettle();
    expect(c.read(readerSettingsProvider).fontSize, 22);
    final preview = t.widget<Text>(
      find.byKey(ReaderSettingsScreen.previewTextKey),
    );
    expect(preview.style!.fontSize, 22);
    await t.tap(find.byTooltip('Diminuir letra'));
    await t.pumpAndSettle();
    expect(c.read(readerSettingsProvider).fontSize, 20);
    expect(find.byType(Slider), findsOneWidget);
  });
}
