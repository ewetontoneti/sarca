import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/bible/chapter_nav.dart';
import 'package:sarca/core/theme/reader_palette.dart';
import 'package:sarca/features/settings/reader_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProviderContainer> makeContainer([
  Map<String, Object> initial = const {},
]) async {
  SharedPreferences.setMockInitialValues(initial);
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  test('padrões', () async {
    final c = await makeContainer();
    final s = c.read(readerSettingsProvider);
    expect(s.fontSize, 20);
    expect(s.background, ReaderBackground.sepia);
    expect(s.translationId, 'blivre');
    expect(s.parallelTranslationId, isNull);
    expect(s.lastPosition, const ChapterPos(43, 1));
  });

  test('limites e passo da fonte', () async {
    final c = await makeContainer();
    final n = c.read(readerSettingsProvider.notifier);
    double size() => c.read(readerSettingsProvider).fontSize;
    n.setFontSize(10);
    expect(size(), 14);
    n.setFontSize(99);
    expect(size(), 40);
    n.setFontSize(21);
    expect(size(), 22);
    n.setFontSize(40);
    n.increase();
    expect(size(), 40);
    n.setFontSize(14);
    n.decrease();
    expect(size(), 14);
    n.increase();
    expect(size(), 16);
  });

  test('persiste e recarrega', () async {
    final c = await makeContainer();
    final n = c.read(readerSettingsProvider.notifier);
    n.setBackground(ReaderBackground.black);
    n.setFontSize(30);
    n.setTranslation('nbv');
    n.setParallel('blivre');
    n.setLastPosition(const ChapterPos(19, 23));

    final prefs = c.read(sharedPreferencesProvider);
    final c2 = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(c2.dispose);
    final s = c2.read(readerSettingsProvider);
    expect(s.background, ReaderBackground.black);
    expect(s.fontSize, 30);
    expect(s.translationId, 'nbv');
    expect(s.parallelTranslationId, 'blivre');
    expect(s.lastPosition, const ChapterPos(19, 23));

    c2.read(readerSettingsProvider.notifier).setParallel(null);
    expect(prefs.containsKey('reader.parallel'), isFalse);
  });

  test('valores corrompidos voltam ao padrão', () async {
    final c = await makeContainer({
      'reader.fontSize': 'abc',
      'reader.background': 'roxo',
      'reader.lastBook': 99,
      'reader.lastChapter': 1,
      'reader.translation': 42,
    });
    final s = c.read(readerSettingsProvider);
    expect(s.fontSize, 20);
    expect(s.background, ReaderBackground.sepia);
    expect(s.lastPosition, const ChapterPos(43, 1));
    expect(s.translationId, 'blivre');
  });

  test('capítulo inexistente salvo volta para João 1', () async {
    final c = await makeContainer({
      'reader.lastBook': 43,
      'reader.lastChapter': 99,
    });
    expect(
      c.read(readerSettingsProvider).lastPosition,
      const ChapterPos(43, 1),
    );
  });

  test('fonte salva fora da faixa é ajustada', () async {
    final c = await makeContainer({'reader.fontSize': 80.0});
    expect(c.read(readerSettingsProvider).fontSize, 40);
  });

  test('paleta: 4 fundos neutros, texto legível', () {
    expect(
      readerPalette(ReaderBackground.light).background,
      const Color(0xFFFFFFFF),
    );
    expect(
      readerPalette(ReaderBackground.sepia).background,
      const Color(0xFFF4ECD8),
    );
    expect(
      readerPalette(ReaderBackground.darkGray).background,
      const Color(0xFF2B2B2B),
    );
    expect(
      readerPalette(ReaderBackground.black).background,
      const Color(0xFF000000),
    );
    for (final b in ReaderBackground.values) {
      final p = readerPalette(b);
      final hi = p.text.computeLuminance(),
          lo = p.background.computeLuminance();
      final ratio = ((hi > lo ? hi : lo) + 0.05) / ((hi > lo ? lo : hi) + 0.05);
      expect(ratio, greaterThanOrEqualTo(7), reason: '$b');
    }
  });
}
