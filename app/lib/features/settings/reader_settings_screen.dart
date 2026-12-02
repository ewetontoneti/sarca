import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/reader_palette.dart';
import '../../core/theme/sarca_theme.dart';
import '../../l10n/app_localizations.dart';
import '../listen/listen_settings.dart';
import '../listen/player_bar.dart';
import '../listen/speaker.dart';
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
          Text(l.listenSection, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(l.voiceSpeed),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final v in kListenSpeeds)
                ChoiceChip(
                  label: Text(speedLabel(v)),
                  selected: ref.watch(listenSettingsProvider).speed == v,
                  onSelected: (_) =>
                      ref.read(listenSettingsProvider.notifier).setSpeed(v),
                ),
            ],
          ),
          const _VoiceTile(),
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

/// Escolha da voz entre as vozes portuguesas instaladas.
class _VoiceTile extends ConsumerWidget {
  const _VoiceTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final chosen = ref.watch(listenSettingsProvider).voiceName;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      minTileHeight: 56,
      leading: const Icon(Icons.record_voice_over),
      title: Text(l.voice),
      subtitle: Text(chosen ?? l.voiceDefault),
      onTap: () async {
        final voices = await ref.read(speakerProvider).voices();
        if (!context.mounted) return;
        final picked = await showModalBottomSheet<String>(
          context: context,
          showDragHandle: true,
          builder: (c) => SafeArea(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final v in voices)
                  ListTile(
                    minTileHeight: 56,
                    title: Text(v.name),
                    subtitle: Text(
                      v.networkRequired
                          ? '${v.locale} · ${l.voiceNeedsInternet}'
                          : v.locale,
                    ),
                    trailing: v.name == chosen ? const Icon(Icons.check) : null,
                    onTap: () => Navigator.of(c).pop(v.name),
                  ),
              ],
            ),
          ),
        );
        if (picked != null) {
          ref.read(listenSettingsProvider.notifier).setVoice(picked);
        }
      },
    );
  }
}
