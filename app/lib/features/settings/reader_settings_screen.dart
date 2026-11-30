import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/reader_palette.dart';
import '../../core/theme/sarca_theme.dart';
import '../../l10n/app_localizations.dart';
import 'reader_settings.dart';

/// Ajustes de leitura: tamanho da letra (14–40) e fundo, com prévia ao vivo.
class ReaderSettingsScreen extends ConsumerWidget {
  const ReaderSettingsScreen({super.key});

  static const previewKey = Key('reader-preview');
  static const previewTextKey = Key('reader-preview-text');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(readerSettingsProvider);
    final n = ref.read(readerSettingsProvider.notifier);
    final palette = readerPalette(s.background);
    final labels = {
      ReaderBackground.light: l.bgLight,
      ReaderBackground.sepia: l.bgSepia,
      ReaderBackground.darkGray: l.bgDarkGray,
      ReaderBackground.black: l.bgBlack,
    };

    return Scaffold(
      appBar: AppBar(title: Text(l.readingSettings)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l.fontSize, style: Theme.of(context).textTheme.titleMedium),
          Row(
            children: [
              IconButton(
                tooltip: l.decreaseFont,
                iconSize: 28,
                onPressed: s.fontSize > kMinFontSize ? n.decrease : null,
                icon: const Icon(Icons.text_decrease),
              ),
              Expanded(
                child: Slider(
                  min: kMinFontSize,
                  max: kMaxFontSize,
                  divisions: 13,
                  value: s.fontSize,
                  label: s.fontSize.round().toString(),
                  onChanged: n.setFontSize,
                ),
              ),
              IconButton(
                tooltip: l.increaseFont,
                iconSize: 28,
                onPressed: s.fontSize < kMaxFontSize ? n.increase : null,
                icon: const Icon(Icons.text_increase),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(l.background, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final b in ReaderBackground.values)
                ChoiceChip(
                  label: Text(labels[b]!),
                  selected: s.background == b,
                  onSelected: (_) => n.setBackground(b),
                ),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            key: previewKey,
            color: palette.background,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.previewVerse,
                  key: previewTextKey,
                  style: TextStyle(
                    fontFamily: kBodyFont,
                    fontSize: s.fontSize,
                    height: 1.5,
                    color: palette.text,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l.previewReference,
                  style: TextStyle(
                    fontFamily: kBodyFont,
                    color: palette.verseNumber,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
