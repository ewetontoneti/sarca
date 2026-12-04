import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/bible/bible_ref.dart';
import '../../core/bible/chapter_nav.dart';
import '../../data/content/bible_repository.dart';
import '../../l10n/app_localizations.dart';
import '../reader/reader_providers.dart';
import '../settings/reader_settings.dart';
import '../today/today_providers.dart';

typedef VerseKey3 = (int book, int chapter, int verse);

/// Nota de contexto e referências cruzadas de um versículo.
final verseStudyProvider = FutureProvider.autoDispose
    .family<(String?, List<BibleRef>), VerseKey3>((ref, v) async {
      final content = ref.watch(contentRepositoryProvider);
      final bible = await ref.watch(bibleRepositoryProvider.future);
      final note = await content.contextNote(v.$1, v.$2, v.$3);
      final refs = await bible.crossRefs(v.$1, v.$2, v.$3);
      return (note, refs);
    });

/// Texto de uma referência (só os versículos dela) na tradução dada.
final refTextProvider = FutureProvider.autoDispose
    .family<String, (String, BibleRef)>((ref, arg) async {
      final (translation, r) = arg;
      final bible = await ref.watch(bibleRepositoryProvider.future);
      final verses = await bible.chapter(
        translation,
        ChapterPos(r.book, r.chapter),
      );
      final from = r.verseStart ?? 1;
      final to = r.verseEnd ?? r.verseStart ?? 9999;
      return verses
          .where((v) => v.verseEnd >= from && v.verse <= to)
          .map((v) => v.text)
          .join(' ');
    });

/// Quantas referências aparecem antes do "Ver mais".
const kStudyFirstRefs = 20;

/// Folha "Estudar este versículo" (extra do Apoiador).
Future<void> showVerseStudy(
  BuildContext context, {
  required int book,
  required int chapter,
  required int verse,
}) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (sheet) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: 0.75,
    maxChildSize: 0.95,
    builder: (_, scroll) => _StudyBody(
      verse: (book, chapter, verse),
      scroll: scroll,
      onOpen: (r) {
        Navigator.of(sheet).pop();
        _openInReader(context, r);
      },
    ),
  ),
);

void _openInReader(BuildContext context, BibleRef r) {
  final container = ProviderScope.containerOf(context, listen: false);
  final pos = ChapterPos(r.book, r.chapter);
  container.read(readerSettingsProvider.notifier).setLastPosition(pos);
  final v = r.verseStart;
  if (v != null) container.read(pendingVerseProvider.notifier).set(pos, v);
}

class _StudyBody extends ConsumerStatefulWidget {
  const _StudyBody({
    required this.verse,
    required this.scroll,
    required this.onOpen,
  });
  final VerseKey3 verse;
  final ScrollController scroll;
  final void Function(BibleRef) onOpen;

  @override
  ConsumerState<_StudyBody> createState() => _StudyBodyState();
}

class _StudyBodyState extends ConsumerState<_StudyBody> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final (b, c, v) = widget.verse;
    final study = ref.watch(verseStudyProvider(widget.verse));
    final data = study.value;
    final translation = ref.watch(
      readerSettingsProvider.select((s) => s.translationId),
    );
    final fontSize = ref.watch(
      readerSettingsProvider.select((s) => s.fontSize),
    );
    final body = theme.textTheme.bodyLarge?.copyWith(fontSize: fontSize);
    final children = <Widget>[
      Text(format(BibleRef(b, c, v, v)), style: theme.textTheme.titleLarge),
      const SizedBox(height: 12),
    ];
    if (data == null && study.hasError) {
      children.add(Text(l.studyLoadError, style: body));
    } else if (data == null) {
      children.add(const Center(child: CircularProgressIndicator()));
    } else {
      final (note, refs) = data;
      if (note != null) {
        children.addAll([
          Text(l.studyContext, style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(note, style: body?.copyWith(height: 1.45)),
          const SizedBox(height: 20),
        ]);
      }
      if (refs.isEmpty) {
        children.add(Text(l.studyNoRefs, style: body));
      } else {
        final shown = _all ? refs : refs.take(kStudyFirstRefs).toList();
        children.addAll([
          Text(l.studySeeAlso, style: theme.textTheme.titleMedium),
          for (final r in shown)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                format(r),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
              subtitle: Text(
                ref.watch(refTextProvider((translation, r))).value ?? '…',
                style: body,
              ),
              onTap: () => widget.onOpen(r),
            ),
          if (!_all && refs.length > kStudyFirstRefs)
            TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(0, 56)),
              onPressed: () => setState(() => _all = true),
              child: Text(l.seeMore),
            ),
        ]);
      }
    }
    return ListView(
      controller: widget.scroll,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: children,
    );
  }
}
