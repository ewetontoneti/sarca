import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/bible/bible_ref.dart';
import '../../core/bible/chapter_nav.dart';
import '../../data/user/user_data_repository.dart';
import '../../l10n/app_localizations.dart';
import '../reader/highlight_colors.dart';
import '../reader/reader_providers.dart';
import '../reader/verse_list.dart';
import '../settings/reader_settings.dart';
import 'progress_providers.dart';

/// Segmento de rota de cada tipo de marca.
const kMarkKindPaths = {
  MarkKind.highlight: 'destaques',
  MarkKind.note: 'anotacoes',
  MarkKind.favorite: 'favoritos',
};

MarkKind? markKindFromPath(String? path) => kMarkKindPaths.entries
    .where((e) => e.value == path)
    .map((e) => e.key)
    .firstOrNull;

/// Lista de destaques, anotações ou favoritos (mais recentes primeiro).
/// Tocar abre o leitor no versículo, destacado por 2 segundos.
class MarksListScreen extends ConsumerWidget {
  const MarksListScreen({super.key, required this.kind});
  final MarkKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final title = switch (kind) {
      MarkKind.highlight => l.highlightsTitle,
      MarkKind.note => l.notesTitle,
      MarkKind.favorite => l.favoritesTitle,
    };
    final entries = ref.watch(marksListProvider(kind));
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: entries.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(l.chapterLoadError)),
        data: (list) => list.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    l.emptyMarks,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
              )
            : ListView.separated(
                itemCount: list.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, i) => _MarkTile(entry: list[i]),
              ),
      ),
    );
  }
}

class _MarkTile extends ConsumerWidget {
  const _MarkTile({required this.entry});
  final MarkEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = entry.ref;
    final pos = ChapterPos(r.book, r.chapter);
    final reference = format(BibleRef(r.book, r.chapter, r.verse, null));
    final bg = ref.watch(readerSettingsProvider.select((s) => s.background));
    final color = entry.color;

    // A nota aparece no lugar do trecho; senão, o texto na tradução atual.
    String? snippet = entry.note;
    if (snippet == null) {
      final tid = ref.watch(currentTranslationProvider).value?.id;
      final verses = tid == null
          ? null
          : ref.watch(chapterVersesProvider((tid, pos))).value;
      final i = verses == null ? null : blockIndexOf(verses, r.verse);
      if (i != null) snippet = verses![i].text;
    }

    return ListTile(
      leading: color == null
          ? null
          : Container(
              width: 16,
              height: 40,
              decoration: BoxDecoration(
                color: highlightFill(color, bg),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
      title: Text(reference),
      subtitle: snippet == null
          ? null
          : Text(snippet, maxLines: 3, overflow: TextOverflow.ellipsis),
      onTap: () {
        ref.read(readerSettingsProvider.notifier).setLastPosition(pos);
        ref.read(pendingVerseProvider.notifier).set(pos, r.verse);
        ref
            .read(readerReturnProvider.notifier)
            .set(GoRouterState.of(context).uri.toString());
        context.go('/biblia');
      },
    );
  }
}
