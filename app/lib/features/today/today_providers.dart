import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/bible/bible_ref.dart';
import '../../core/bible/chapter_nav.dart';
import '../../core/content/devotional.dart';
import '../../core/current_day.dart';
import '../../data/content/bible_repository.dart';
import '../../data/content/content_repository.dart';
import '../../data/user/user_data_repository.dart';
import '../about/credits_screen.dart';
import '../reader/reader_providers.dart';
import '../reader/verse_list.dart';

final contentRepositoryProvider = Provider<ContentRepository>(
  (ref) => ContentRepository(ref.watch(assetTextLoaderProvider)),
);

/// Chave 'MM-DD' de hoje; vira à meia-noite e ao voltar do segundo plano.
final todayKeyProvider = Provider<String>(
  (ref) => ref.watch(currentDayProvider).substring(5),
);

/// Devocional do dia 'MM-DD', ou null se o dia ainda não tem texto.
final devotionalForDayProvider = FutureProvider.family<Devotional?, String>(
  (ref, mmdd) => ref.watch(contentRepositoryProvider).devotional(mmdd),
);

/// Devocional de hoje, ou null se o dia ainda não tem texto.
final todayDevotionalProvider = FutureProvider<Devotional?>(
  (ref) =>
      ref.watch(devotionalForDayProvider(ref.watch(todayKeyProvider)).future),
);

typedef VerseOfDay = ({BibleRef ref, String text, String translationShort});

/// Versículo do dia na tradução atual. Junta os blocos que cobrem o
/// intervalo (um combinado 18-19 entra uma vez). Se a tradução atual não
/// tiver o versículo, usa a BLIVRE: o cartão nunca fica vazio.
final verseOfDayProvider = FutureProvider<VerseOfDay>((ref) async {
  final bibleRef = await ref
      .watch(contentRepositoryProvider)
      .verseOfDay(ref.watch(todayKeyProvider));
  final bible = await ref.watch(bibleRepositoryProvider.future);
  final current = await ref.watch(currentTranslationProvider.future);
  final pos = ChapterPos(bibleRef.book, bibleRef.chapter);
  final start = bibleRef.verseStart ?? 1;
  final end = bibleRef.verseEnd ?? start;

  Future<String?> textIn(String translationId) async {
    final verses = await bible.chapter(translationId, pos);
    final blocks = <int>[];
    for (var v = start; v <= end; v++) {
      final i = blockIndexOf(verses, v);
      if (i != null && !blocks.contains(i)) blocks.add(i);
    }
    if (blocks.isEmpty) return null;
    return blocks.map((i) => verses[i].text).join(' ');
  }

  final text = await textIn(current.id);
  if (text != null) {
    return (ref: bibleRef, text: text, translationShort: current.shortName);
  }
  final translations = await ref.watch(translationsProvider.future);
  final blivre = translations.firstWhere(
    (t) => t.id == 'blivre',
    orElse: () => translations.first,
  );
  return (
    ref: bibleRef,
    text: await textIn(blivre.id) ?? '',
    translationShort: blivre.shortName,
  );
});

/// Se o devocional do dia 'AAAA-MM-DD' já foi lido.
final devotionalReadOnProvider = StreamProvider.family<bool, String>((
  ref,
  dayKey,
) async* {
  final repo = await ref.watch(userDataRepositoryProvider.future);
  yield* repo.watchDevotionalRead(dayKey);
});

/// Se o devocional de hoje já foi lido.
final devotionalReadTodayProvider = StreamProvider<bool>((ref) async* {
  final repo = await ref.watch(userDataRepositoryProvider.future);
  yield* repo.watchDevotionalRead(ref.watch(currentDayProvider));
});
