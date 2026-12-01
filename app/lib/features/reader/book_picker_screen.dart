import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/bible/books.dart';
import '../../core/bible/chapter_nav.dart';
import '../../l10n/app_localizations.dart';
import '../progress/progress_providers.dart';

/// Grade de livros (abreviações), separada em Antigo e Novo Testamento.
/// [onBook] decide o que acontece ao tocar; o padrão abre os capítulos.
class BookPickerScreen extends ConsumerWidget {
  const BookPickerScreen({super.key, this.onBook});
  final void Function(BuildContext context, Book book)? onBook;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final read = ref.watch(readChaptersProvider).value ?? const <int>{};
    bool bookDone(Book b) => [
      for (var c = 1; c <= b.chapters; c++)
        chapterIndex(ChapterPos(b.number, c)),
    ].every(read.contains);
    final done = {
      for (var i = 0; i < kBooks.length; i++)
        if (bookDone(kBooks[i])) i,
    };
    void tap(Book b) => onBook != null
        ? onBook!(context, b)
        : context.go('/biblia/livros/${b.number}');
    return Scaffold(
      appBar: AppBar(title: Text(l.chooseBook)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Section(l.oldTestament),
          PickerGrid(
            labels: [for (final b in kBooks.take(39)) b.abbrev],
            tooltips: [for (final b in kBooks.take(39)) b.name],
            done: {
              for (final i in done)
                if (i < 39) i,
            },
            onTap: (i) => tap(kBooks[i]),
          ),
          const SizedBox(height: 24),
          _Section(l.newTestament),
          PickerGrid(
            labels: [for (final b in kBooks.skip(39)) b.abbrev],
            tooltips: [for (final b in kBooks.skip(39)) b.name],
            done: {
              for (final i in done)
                if (i >= 39) i - 39,
            },
            onTap: (i) => tap(kBooks[39 + i]),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(text, style: Theme.of(context).textTheme.titleLarge),
  );
}

/// Grade de botões grandes (≥ 56 dp) usada para livros e capítulos.
class PickerGrid extends StatelessWidget {
  const PickerGrid({
    super.key,
    required this.labels,
    required this.onTap,
    this.tooltips,
    this.done = const {},
    this.minTile = 64,
  });

  final List<String> labels;
  final List<String>? tooltips;
  final void Function(int index) onTap;

  /// Índices já lidos: ✓, fundo secondaryContainer e "lido" no TalkBack.
  final Set<int> done;
  final double minTile;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, c) {
        final columns = max(4, c.maxWidth ~/ minTile);
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.1,
          ),
          itemCount: labels.length,
          itemBuilder: (context, i) {
            final isDone = done.contains(i);
            final textStyle = Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: isDone ? scheme.onSecondaryContainer : null,
            );
            final tile = Material(
              color: isDone
                  ? scheme.secondaryContainer
                  : scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                enableFeedback: false,
                onTap: () => onTap(i),
                child: Stack(
                  children: [
                    Center(child: Text(labels[i], style: textStyle)),
                    if (isDone)
                      Positioned(
                        top: 4,
                        right: 4,
                        child: Icon(
                          Icons.check,
                          size: 16,
                          color: scheme.onSecondaryContainer,
                        ),
                      ),
                  ],
                ),
              ),
            );
            final tip = tooltips?[i];
            final name = tip ?? labels[i];
            final l = AppLocalizations.of(context);
            final withSemantics = isDone
                ? Semantics(
                    label: '$name, ${l.readSemantics}',
                    button: true,
                    excludeSemantics: true,
                    onTap: () => onTap(i),
                    child: tile,
                  )
                : tile;
            return tip == null
                ? withSemantics
                : Tooltip(
                    message: tip,
                    excludeFromSemantics: isDone,
                    child: withSemantics,
                  );
          },
        );
      },
    );
  }
}
