import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/bible/bible_ref.dart';
import '../../core/bible/chapter_nav.dart';
import '../../data/content/bible_repository.dart';
import '../../data/user/user_data_repository.dart';
import '../../l10n/app_localizations.dart';
import '../progress/progress_providers.dart';
import '../report/report_error.dart';
import '../share/share_sheet.dart';
import '../study/verse_study_sheet.dart';
import '../supporter/supporter_gate.dart';
import 'highlight_colors.dart';
import 'note_editor.dart';

/// Nomes das 6 cores, na ordem de [kHighlightBase].
List<String> highlightColorNames(AppLocalizations l) => [
  l.colorYellow,
  l.colorGreen,
  l.colorBlue,
  l.colorPink,
  l.colorOrange,
  l.colorPurple,
];

/// Folha com as ações de um versículo: cor, anotação, favorito e copiar.
/// As marcas ficam no versículo inicial do bloco (18 em "18-19").
Future<void> showVerseActions(
  BuildContext context,
  WidgetRef ref, {
  required Verse verse,
  required ChapterPos pos,
  required String translationShort,
}) {
  final key = (book: pos.book, chapter: pos.chapter, verse: verse.verse);
  final reference = format(
    BibleRef(pos.book, pos.chapter, verse.verse, verse.verseEnd),
  );
  final messenger = ScaffoldMessenger.of(context);
  // O editor de anotação abre a partir da página, não da folha (que fecha).
  final pageContext = context;
  final pageRef = ref;

  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheet) => Consumer(
      builder: (context, ref, _) {
        final l = AppLocalizations.of(context);
        final marks =
            ref.watch(chapterMarksProvider((pos.book, pos.chapter))).value ??
            const VerseMarks();
        final current = marks.colors[verse.verse];
        final hasNote = marks.notes.contains(verse.verse);
        final isFavorite = marks.favorites.contains(verse.verse);
        Future<UserDataRepository> repo() =>
            ref.read(userDataRepositoryProvider.future);
        // A folha pode ter sido arrastada para baixo durante a gravação.
        void close() {
          if (sheet.mounted) Navigator.of(sheet).pop();
        }

        final names = highlightColorNames(l);

        // Rola quando a letra é grande ou a tela é pequena.
        return SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    reference,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (var c = 0; c < kHighlightBase.length; c++)
                        Semantics(
                          label: names[c],
                          button: true,
                          selected: current == c,
                          excludeSemantics: true,
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            enableFeedback: false,
                            onTap: () async {
                              await (await repo()).setHighlight(key, c);
                              close();
                            },
                            child: Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: kHighlightBase[c],
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Theme.of(context).colorScheme.outline,
                                ),
                              ),
                              child: current == c
                                  ? const Icon(
                                      Icons.check,
                                      color: Colors.black87,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (current != null)
                    ListTile(
                      leading: const Icon(Icons.format_color_reset),
                      title: Text(l.removeHighlight),
                      onTap: () async {
                        await (await repo()).removeHighlight(key);
                        close();
                      },
                    ),
                  ListTile(
                    leading: const Icon(Icons.edit_note),
                    title: Text(hasNote ? l.editNote : l.addNote),
                    onTap: () async {
                      final r = await repo();
                      final existing = await r.noteFor(key);
                      close();
                      if (!pageContext.mounted) return;
                      await showNoteEditor(
                        pageContext,
                        reference: reference,
                        initial: existing,
                        onSave: (text) => r.saveNote(key, text),
                      );
                    },
                  ),
                  ListTile(
                    leading: Icon(isFavorite ? Icons.star : Icons.star_border),
                    title: Text(isFavorite ? l.unfavorite : l.favorite),
                    onTap: () async {
                      await (await repo()).toggleFavorite(key);
                      close();
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.menu_book),
                    title: Text(l.studyVerse),
                    trailing: const SupporterLock(),
                    onTap: () async {
                      close();
                      if (!pageContext.mounted) return;
                      final ok = await ensureSupporter(
                        pageContext,
                        pageRef,
                        SupporterExtra.study,
                      );
                      if (!ok || !pageContext.mounted) return;
                      await showVerseStudy(
                        pageContext,
                        book: pos.book,
                        chapter: pos.chapter,
                        verse: verse.verse,
                      );
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.copy),
                    title: Text(l.copyVerse),
                    onTap: () async {
                      await Clipboard.setData(
                        ClipboardData(
                          text:
                              '${verse.text}\n— $reference ($translationShort)',
                        ),
                      );
                      close();
                      messenger.showSnackBar(SnackBar(content: Text(l.copied)));
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.image_outlined),
                    title: Text(l.shareImage),
                    onTap: () {
                      close();
                      if (!pageContext.mounted) return;
                      showShareSheet(
                        pageContext,
                        text: verse.text,
                        reference: '$reference · $translationShort',
                      );
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.flag_outlined),
                    title: Text(l.reportError),
                    onTap: () {
                      close();
                      if (!pageContext.mounted) return;
                      reportError(
                        pageContext,
                        pageRef,
                        where: '$reference ($translationShort)',
                        quoted: verse.text,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
