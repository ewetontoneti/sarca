import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/bible/books.dart';
import '../listen/read_aloud_controller.dart';
import '../../core/bible/chapter_nav.dart';
import '../../core/theme/reader_palette.dart';
import '../../core/theme/sarca_colors.dart';
import '../../l10n/app_localizations.dart';
import '../reader/reader_providers.dart';
import '../reader/verse_list.dart';
import '../settings/reader_settings.dart';
import 'screen_awake.dart';

/// Modo culto: tela cheia e sempre acesa, fundo preto, letra de no mínimo 32,
/// botões grandes e nenhum som.
class WorshipModeScreen extends ConsumerStatefulWidget {
  const WorshipModeScreen({super.key});

  static const minFontSize = 32.0;

  @override
  ConsumerState<WorshipModeScreen> createState() => _WorshipModeScreenState();
}

class _WorshipModeScreenState extends ConsumerState<WorshipModeScreen> {
  late final ScreenAwake _awake;

  @override
  void initState() {
    super.initState();
    _awake = ref.read(screenAwakeProvider);
    _awake.enable();
    // Modo culto é zero som: para a voz que estiver tocando.
    ref.read(readAloudProvider.notifier).stop();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    _awake.disable();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _go(ChapterPos? pos) {
    if (pos != null) {
      ref.read(readerSettingsProvider.notifier).setLastPosition(pos);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final settings = ref.watch(readerSettingsProvider);
    final translation = ref.watch(currentTranslationProvider).value;
    final pos = settings.lastPosition;
    final fontSize = max(settings.fontSize, WorshipModeScreen.minFontSize);
    final style = FilledButton.styleFrom(
      enableFeedback: false,
      minimumSize: const Size(64, 72),
      backgroundColor: const Color(0xFF1E1E1E),
      foregroundColor: SarcaColors.chama,
      textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
    );
    final prev = previousChapter(pos), next = nextChapter(pos);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/biblia');
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: l.exitWorship,
                  enableFeedback: false,
                  iconSize: 32,
                  color: SarcaColors.chama,
                  icon: const Icon(Icons.close),
                  onPressed: () => context.go('/biblia'),
                ),
              ),
              Expanded(
                child: translation == null
                    ? const SizedBox.expand()
                    : ref
                          .watch(chapterVersesProvider((translation.id, pos)))
                          .when(
                            loading: () => const SizedBox.expand(),
                            error: (_, _) => Center(
                              child: Text(
                                l.chapterLoadError,
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                            data: (verses) => VerseList(
                              key: ValueKey(pos),
                              verses: verses,
                              fontSize: fontSize,
                              background: ReaderBackground.black,
                            ),
                          ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Tooltip(
                      message: l.previousChapter,
                      child: FilledButton(
                        style: style,
                        onPressed: prev == null ? null : () => _go(prev),
                        child: const Icon(Icons.chevron_left, size: 36),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Tooltip(
                        message: l.chooseBookAndChapter,
                        child: FilledButton(
                          style: style,
                          onPressed: () => context.go('/culto/livros'),
                          child: Text(
                            '${bookByNumber(pos.book).name} ${pos.chapter}',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Tooltip(
                      message: l.nextChapter,
                      child: FilledButton(
                        style: style,
                        onPressed: next == null ? null : () => _go(next),
                        child: const Icon(Icons.chevron_right, size: 36),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
