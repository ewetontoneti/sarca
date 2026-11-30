import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/bible/books.dart';
import '../../core/bible/chapter_nav.dart';
import '../../core/theme/reader_palette.dart';
import '../../l10n/app_localizations.dart';
import '../settings/reader_settings.dart';
import 'reader_providers.dart';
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

    // Mudança de posição vinda de fora (seletor, busca): pula para a página.
    ref.listen(readerSettingsProvider.select((s) => s.lastPosition), (_, next) {
      final c = _controller;
      if (c != null && c.hasClients && c.page?.round() != chapterIndex(next)) {
        c.jumpToPage(chapterIndex(next));
      }
    });

    final pos = settings.lastPosition;
    final book = bookByNumber(pos.book);

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        title: Tooltip(
          message: l.chooseBookAndChapter,
          child: InkWell(
            onTap: () => context.go('/biblia/livros'),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${book.name} ${pos.chapter}'),
                  const SizedBox(width: 8),
                  if (translation.value case final t?)
                    Text(t.shortName, style: Theme.of(context).textTheme.labelMedium),
                  const Icon(Icons.arrow_drop_down),
                ],
              ),
            ),
          ),
        ),
      ),
      body: translation.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => _LoadError(onRetry: () => ref.invalidate(currentTranslationProvider)),
        data: (t) => PageView.builder(
          controller: _controllerFor(pos),
          itemCount: kTotalChapters,
          onPageChanged: (i) =>
              ref.read(readerSettingsProvider.notifier).setLastPosition(chapterAt(i)),
          itemBuilder: (_, i) => _ChapterPage(translationId: t.id, pos: chapterAt(i)),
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
    final key = (translationId, pos);
    return ref.watch(chapterVersesProvider(key)).when(
          loading: () => const SizedBox.expand(),
          error: (_, _) =>
              _LoadError(onRetry: () => ref.invalidate(chapterVersesProvider(key))),
          data: (verses) => VerseList(
            verses: verses,
            fontSize: settings.fontSize,
            background: settings.background,
          ),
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
