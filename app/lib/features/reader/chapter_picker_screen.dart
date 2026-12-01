import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/bible/books.dart';
import '../../core/bible/chapter_nav.dart';
import '../../l10n/app_localizations.dart';
import '../progress/progress_providers.dart';
import '../settings/reader_settings.dart';
import 'book_picker_screen.dart';

/// Grade de capítulos de um livro. Ao escolher, salva a posição e volta ao leitor.
class ChapterPickerScreen extends ConsumerWidget {
  const ChapterPickerScreen({
    super.key,
    required this.book,
    this.returnTo = '/biblia',
  });
  final Book book;
  final String returnTo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final read =
        ref.watch(readChaptersOfBookProvider(book.number)).value ?? const {};
    return Scaffold(
      appBar: AppBar(
        title: Text(book.name),
        actions: [
          IconButton(
            tooltip: AppLocalizations.of(context).backToReading,
            icon: const Icon(Icons.close),
            onPressed: () => context.go(returnTo),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              AppLocalizations.of(context).chooseChapter,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          PickerGrid(
            labels: [for (var c = 1; c <= book.chapters; c++) '$c'],
            done: {for (final c in read) c - 1},
            onTap: (i) {
              ref
                  .read(readerSettingsProvider.notifier)
                  .setLastPosition(ChapterPos(book.number, i + 1));
              context.go(returnTo);
            },
          ),
        ],
      ),
    );
  }
}
