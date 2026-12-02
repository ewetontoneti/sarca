import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/bible/bible_ref.dart';
import '../../core/bible/chapter_nav.dart';
import '../../data/content/bible_repository.dart';
import '../../data/content/content_repository.dart';
import '../reader/reader_providers.dart';
import '../reader/verse_list.dart';
import 'today_providers.dart';

typedef VerseOfDay = ({BibleRef ref, String text, String translationShort});

/// Versículo do dia de qualquer data, numa tradução. Junta os blocos que
/// cobrem o intervalo (um combinado 18-19 entra uma vez). Se a tradução não
/// tiver o versículo, usa a BLIVRE: o cartão nunca fica vazio.
class VerseOfDayService {
  VerseOfDayService(this._content, this._bible, this._translations);

  final ContentRepository _content;
  final BibleRepository _bible;
  final List<Translation> _translations;

  Future<VerseOfDay> forDay(String monthDay, String translationId) async {
    final bibleRef = await _content.verseOfDay(monthDay);
    final pos = ChapterPos(bibleRef.book, bibleRef.chapter);
    final start = bibleRef.verseStart ?? 1;
    final end = bibleRef.verseEnd ?? start;

    Future<String?> textIn(String id) async {
      final verses = await _bible.chapter(id, pos);
      final blocks = <int>[];
      for (var v = start; v <= end; v++) {
        final i = blockIndexOf(verses, v);
        if (i != null && !blocks.contains(i)) blocks.add(i);
      }
      if (blocks.isEmpty) return null;
      return blocks.map((i) => verses[i].text).join(' ');
    }

    final current = _translations.firstWhere(
      (t) => t.id == translationId,
      orElse: () => _translations.first,
    );
    final text = await textIn(current.id);
    if (text != null) {
      return (ref: bibleRef, text: text, translationShort: current.shortName);
    }
    final blivre = _translations.firstWhere(
      (t) => t.id == 'blivre',
      orElse: () => _translations.first,
    );
    return (
      ref: bibleRef,
      text: await textIn(blivre.id) ?? '',
      translationShort: blivre.shortName,
    );
  }
}

final verseOfDayServiceProvider = FutureProvider<VerseOfDayService>(
  (ref) async => VerseOfDayService(
    ref.watch(contentRepositoryProvider),
    await ref.watch(bibleRepositoryProvider.future),
    await ref.watch(translationsProvider.future),
  ),
);
