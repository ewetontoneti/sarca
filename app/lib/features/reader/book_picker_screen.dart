import 'dart:math';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/bible/books.dart';
import '../../l10n/app_localizations.dart';

/// Grade de livros (abreviações), separada em Antigo e Novo Testamento.
/// [onBook] decide o que acontece ao tocar; o padrão abre os capítulos.
class BookPickerScreen extends StatelessWidget {
  const BookPickerScreen({super.key, this.onBook});
  final void Function(BuildContext context, Book book)? onBook;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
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
            onTap: (i) => tap(kBooks[i]),
          ),
          const SizedBox(height: 24),
          _Section(l.newTestament),
          PickerGrid(
            labels: [for (final b in kBooks.skip(39)) b.abbrev],
            tooltips: [for (final b in kBooks.skip(39)) b.name],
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
    this.minTile = 64,
  });

  final List<String> labels;
  final List<String>? tooltips;
  final void Function(int index) onTap;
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
            final tile = Material(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                enableFeedback: false,
                onTap: () => onTap(i),
                child: Center(
                  child: Text(
                    labels[i],
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            );
            final tip = tooltips?[i];
            return tip == null ? tile : Tooltip(message: tip, child: tile);
          },
        );
      },
    );
  }
}
