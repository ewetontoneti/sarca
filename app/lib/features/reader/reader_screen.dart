import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/bible/books.dart';
import '../../core/bible/chapter_nav.dart';
import '../../core/theme/reader_palette.dart';
import '../../data/content/bible_repository.dart';
import '../../l10n/app_localizations.dart';
import '../listen/listen_sources.dart';
import '../progress/progress_providers.dart';
import '../settings/reader_settings.dart';
import 'chapter_done_footer.dart';
import 'parallel_view.dart';
import 'reader_providers.dart';
import 'translation_sheet.dart';
import 'verse_actions_sheet.dart';
import 'verse_list.dart';

/// Leitor da Bíblia: um capítulo por página, deslizando para os lados.
class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({super.key});

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen> {
  PageController? _controller;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  PageController _controllerFor(ChapterPos pos) =>
      _controller ??= PageController(initialPage: chapterIndex(pos));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final settings = ref.watch(readerSettingsProvider);
    final translation = ref.watch(currentTranslationProvider);
    final palette = readerPalette(settings.background);

    // A leitura em voz alta passou para o próximo capítulo: o leitor vai junto.
    ref.listen(listeningVerseProvider.select((v) => v?.pos), (_, next) {
      if (next != null) {
        ref.read(readerSettingsProvider.notifier).setLastPosition(next);
      }
    });

    // Mudança de posição vinda de fora (seletor, busca): pula para a página.
    ref.listen(readerSettingsProvider.select((s) => s.lastPosition), (_, next) {
      final c = _controller;
      if (c != null && c.hasClients && c.page?.round() != chapterIndex(next)) {
        c.jumpToPage(chapterIndex(next));
      }
    });

    final pos = settings.lastPosition;
    final book = bookByNumber(pos.book);
    final returnTo = ref.watch(readerReturnProvider);

    void goBack() {
      ref.read(readerReturnProvider.notifier).clear();
      context.go(returnTo!);
    }

    // O voltar do Android faz o mesmo que a seta.
    return PopScope(
      canPop: returnTo == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && returnTo != null) goBack();
      },
      child: Scaffold(
        backgroundColor: palette.background,
        appBar: AppBar(
          leading: returnTo == null
              ? null
              : IconButton(
                  tooltip: l.back,
                  icon: const Icon(Icons.arrow_back),
                  onPressed: goBack,
                ),
          title: Tooltip(
            message: l.chooseBookAndChapter,
            child: InkWell(
              onTap: () {
                ref.read(readerReturnProvider.notifier).clear();
                context.go('/biblia/livros');
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // O nome do livro tem prioridade sobre a sigla.
                    Flexible(
                      flex: 3,
                      child: Text(
                        '${book.name} ${pos.chapter}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Com letra grande no celular, a sigla também encolhe.
                    if (translation.value case final t?)
                      Flexible(
                        child: Text(
                          t.shortName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      ),
                    const Icon(Icons.arrow_drop_down),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            IconButton(
              tooltip: l.listenChapter,
              icon: const Icon(Icons.headphones),
              onPressed: () => ref.read(listenActionsProvider).chapter(pos),
            ),
            IconButton(
              tooltip: l.search,
              icon: const Icon(Icons.search),
              onPressed: () {
                ref.read(readerReturnProvider.notifier).clear();
                context.go('/biblia/busca');
              },
            ),
            IconButton(
              tooltip: l.worshipMode,
              icon: const Icon(Icons.church_outlined),
              onPressed: () => context.go('/culto'),
            ),
            _ReaderMenu(),
          ],
        ),
        body: translation.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          // Refaz desde a instalação do banco (ex.: falta de espaço na 1ª vez).
          error: (_, _) => _LoadError(
            onRetry: () {
              ref.invalidate(contentDatabaseProvider);
              ref.invalidate(bibleRepositoryProvider);
            },
          ),
          data: (t) => PageView.builder(
            controller: _controllerFor(pos),
            itemCount: kTotalChapters,
            onPageChanged: (i) {
              final pos = chapterAt(i);
              ref.read(readerSettingsProvider.notifier).setLastPosition(pos);
              // Saiu do capítulo destacado: o destaque não volta depois.
              final pending = ref.read(pendingVerseProvider);
              if (pending != null && pending.pos != pos) {
                ref.read(pendingVerseProvider.notifier).clear();
              }
            },
            itemBuilder: (_, i) =>
                _ChapterPage(translationId: t.id, pos: chapterAt(i)),
          ),
        ),
      ),
    );
  }
}

class _ChapterPage extends ConsumerWidget {
  const _ChapterPage({required this.translationId, required this.pos});
  final String translationId;
  final ChapterPos pos;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(readerSettingsProvider);
    final parallel = ref.watch(parallelTranslationProvider).value;
    final main = ref.watch(currentTranslationProvider).value;
    final key = (translationId, pos);
    final mainVerses = ref.watch(chapterVersesProvider(key));
    final pending = ref.watch(pendingVerseProvider);
    final listening = ref.watch(listeningVerseProvider);
    final listeningVerse = listening?.pos == pos ? listening?.verse : null;
    final marks = ref
        .watch(chapterMarksProvider((pos.book, pos.chapter)))
        .value;
    VerseTapCallback tapFor(String short) =>
        (verse) => showVerseActions(
          context,
          ref,
          verse: verse,
          pos: pos,
          translationShort: short,
        );
    void retry() {
      ref.invalidate(chapterVersesProvider(key));
      if (parallel != null) {
        ref.invalidate(chapterVersesProvider((parallel.id, pos)));
      }
    }

    if (parallel == null || main == null) {
      return mainVerses.when(
        loading: () => const SizedBox.expand(),
        error: (_, _) => _LoadError(onRetry: retry),
        data: (verses) => VerseList(
          verses: verses,
          fontSize: settings.fontSize,
          background: settings.background,
          highlightVerse: pending?.pos == pos ? pending?.verse : null,
          onHighlightDone: () =>
              ref.read(pendingVerseProvider.notifier).clear(),
          listeningVerse: listeningVerse,
          marks: marks,
          onVerseTap: tapFor(main?.shortName ?? ''),
          footer: ChapterDoneFooter(pos: pos),
        ),
      );
    }
    final other = ref.watch(chapterVersesProvider((parallel.id, pos)));
    if (mainVerses.hasError || other.hasError) {
      return _LoadError(onRetry: retry);
    }
    final left = mainVerses.value, right = other.value;
    if (left == null || right == null) return const SizedBox.expand();
    return ParallelView(
      rows: alignVerses(left, right),
      leftLabel: main.shortName,
      rightLabel: parallel.shortName,
      fontSize: settings.fontSize,
      background: settings.background,
      highlightVerse: pending?.pos == pos ? pending?.verse : null,
      onHighlightDone: () => ref.read(pendingVerseProvider.notifier).clear(),
      marks: marks,
      onLeftTap: tapFor(main.shortName),
      onRightTap: tapFor(parallel.shortName),
      footer: ChapterDoneFooter(pos: pos),
    );
  }
}

enum _MenuAction { translation, sideBySide }

class _ReaderMenu extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final list = ref.watch(translationsProvider).value ?? const [];
    final parallelOn = ref.watch(parallelTranslationProvider).value != null;
    return PopupMenuButton<_MenuAction>(
      tooltip: l.moreOptions,
      onSelected: (a) {
        switch (a) {
          case _MenuAction.translation:
            showTranslationSheet(context, ref);
          case _MenuAction.sideBySide:
            final n = ref.read(readerSettingsProvider.notifier);
            if (parallelOn) {
              n.setParallel(null);
            } else {
              final main = ref.read(currentTranslationProvider).value?.id;
              final other = list.where((t) => t.id != main).firstOrNull;
              if (other != null) n.setParallel(other.id);
            }
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          value: _MenuAction.translation,
          child: Text(l.translation),
        ),
        if (list.length > 1)
          CheckedPopupMenuItem(
            value: _MenuAction.sideBySide,
            checked: parallelOn,
            child: Text(l.sideBySide),
          ),
      ],
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l.chapterLoadError, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: Text(l.tryAgain)),
          ],
        ),
      ),
    );
  }
}
