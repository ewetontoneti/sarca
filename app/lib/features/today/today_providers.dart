import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/content/devotional.dart';
import '../../core/current_day.dart';
import '../../data/content/content_repository.dart';
import '../../data/user/user_data_repository.dart';
import '../about/credits_screen.dart';
import '../reader/reader_providers.dart';
import 'verse_of_day_service.dart';

export 'verse_of_day_service.dart' show VerseOfDay, verseOfDayServiceProvider;

final contentRepositoryProvider = Provider<ContentRepository>(
  (ref) => ContentRepository(ref.watch(assetTextLoaderProvider)),
);

/// Chave 'MM-DD' de hoje; vira à meia-noite e ao voltar do segundo plano.
final todayKeyProvider = Provider<String>(
  (ref) => ref.watch(currentDayProvider).substring(5),
);

/// Devocional da data 'AAAA-MM-DD' (com os especiais das datas móveis), ou
/// null se o dia ainda não tem texto.
final devotionalForDayProvider = FutureProvider.family<Devotional?, String>(
  (ref, day) => ref.watch(contentRepositoryProvider).devotional(day),
);

/// Devocional de hoje, ou null se o dia ainda não tem texto.
final todayDevotionalProvider = FutureProvider<Devotional?>(
  (ref) =>
      ref.watch(devotionalForDayProvider(ref.watch(currentDayProvider)).future),
);

/// Versículo do dia de hoje na tradução atual.
final verseOfDayProvider = FutureProvider<VerseOfDay>((ref) async {
  final service = await ref.watch(verseOfDayServiceProvider.future);
  final current = await ref.watch(currentTranslationProvider.future);
  return service.forDay(ref.watch(todayKeyProvider), current.id);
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
