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
  const BookPickerScreen({super.key, this.onBook, this.closeTo = '/biblia'});
  final void Function(BuildContext context, Book book)? onBook;

  /// Para onde o X ("Voltar à leitura") leva.
  final String closeTo;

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
    final groups = [
      (l.groupLaw, 1, 5),
      (l.groupHistory, 6, 17),
      (l.groupPoetry, 18, 22),
      (l.groupMajorProphets, 23, 27),
      (l.groupMinorProphets, 28, 39),
      (l.groupGospels, 40, 43),
      (l.groupActs, 44, 44),
      (l.groupPaul, 45, 57),
      (l.groupGeneral, 58, 65),
      (l.groupRevelation, 66, 66),
    ];
    Widget group(int g) {
      final (name, first, last) = groups[g];
      final books = kBooks.sublist(first - 1, last);
      final tint = bookGroupTint(context, g % 5);
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(name, style: Theme.of(context).textTheme.titleSmall),
            ),
            PickerGrid(
              labels: [for (final b in books) b.name],
              minTile: 170,
              minColumns: 2,
              aspectRatio: 2.8,
              done: {
                for (var i = 0; i < books.length; i++)
                  if (done.contains(first - 1 + i)) i,
              },
              color: tint,
              onTap: (i) => tap(books[i]),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l.chooseBook),
        actions: [
          IconButton(
            tooltip: l.backToReading,
            icon: const Icon(Icons.close),
            onPressed: () => context.go(closeTo),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Section(l.oldTestament),
          for (var g = 0; g < 5; g++) group(g),
          const SizedBox(height: 8),
          _Section(l.newTestament),
          for (var g = 5; g < groups.length; g++) group(g),
        ],
      ),
    );
  }
}

/// Tom de fundo de cada grupo de livros (5 tons que se repetem nos dois
/// Testamentos). Todos mantêm o texto vinho com contraste alto.
Color bookGroupTint(BuildContext context, int i) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  const light = [
    Color(0xFFF3D3BC), // pêssego
    Color(0xFFEEDDB2), // mel
    Color(0xFFE4D6C3), // areia
    Color(0xFFEFCDC6), // argila
    Color(0xFFDCE0C8), // oliva clara
  ];
  const darkTints = [
    Color(0xFF55291E),
    Color(0xFF4D3A1A),
    Color(0xFF443528),
    Color(0xFF552A2E),
    Color(0xFF3B4028),
  ];
  return (dark ? darkTints : light)[i];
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
    this.color,
    this.minTile = 64,
    this.minColumns = 4,
    this.aspectRatio = 1.1,
  });

  final List<String> labels;
  final List<String>? tooltips;
  final void Function(int index) onTap;

  /// Índices já lidos: ✓, fundo na cor principal e "lido" no TalkBack.
  final Set<int> done;

  /// Fundo dos botões não lidos (padrão: surfaceContainerHighest).
  final Color? color;
  final double minTile;
  final int minColumns;

  /// Largura ÷ altura de cada botão.
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, c) {
        final columns = max(minColumns, c.maxWidth ~/ minTile);
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: aspectRatio,
          ),
          itemCount: labels.length,
          itemBuilder: (context, i) {
            final isDone = done.contains(i);
            final textStyle = Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: isDone ? scheme.onPrimary : scheme.onSurface,
            );
            final tile = Material(
              color: isDone
                  ? scheme.primary
                  : color ?? scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                enableFeedback: false,
                onTap: () => onTap(i),
                child: Stack(
                  children: [
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            labels[i],
                            style: textStyle,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                    if (isDone)
                      Positioned(
                        top: 4,
                        right: 4,
                        child: Icon(
                          Icons.check,
                          size: 16,
                          color: scheme.onPrimary,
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
