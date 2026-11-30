import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/bible/books.dart';
import '../../core/bible/chapter_nav.dart';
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
    return Scaffold(
      appBar: AppBar(title: Text(book.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PickerGrid(
            labels: [for (var c = 1; c <= book.chapters; c++) '$c'],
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
