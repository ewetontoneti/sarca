import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock.dart';
import '../../core/current_day.dart';
import '../../core/progress/reading_progress.dart';
import '../../core/progress/streak.dart';
import '../../data/user/user_data_repository.dart';
import 'progress_service.dart';

final progressServiceProvider = FutureProvider<ProgressService>(
  (ref) async => ProgressService(
    await ref.watch(userDataRepositoryProvider.future),
    ref.watch(clockProvider),
  ),
);

final activeDaysProvider = StreamProvider<Set<String>>((ref) async* {
  final repo = await ref.watch(userDataRepositoryProvider.future);
  yield* repo.watchActiveDays();
});

/// Sequência de hoje: recalculada quando os dias de atividade mudam e
/// quando o dia vira (meia-noite ou volta do segundo plano).
final streakProvider = FutureProvider<StreakInfo>((ref) async {
  final days = await ref.watch(activeDaysProvider.future);
  return computeStreak(days, ref.watch(currentDayProvider));
});

/// Índices globais (0..1188) dos capítulos lidos.
final readChaptersProvider = StreamProvider<Set<int>>((ref) async* {
  final repo = await ref.watch(userDataRepositoryProvider.future);
  yield* repo.watchReadChapterIndexes();
});

final percentReadProvider = FutureProvider<double>(
  (ref) async => percentRead(await ref.watch(readChaptersProvider.future)),
);

final achievementsProvider = StreamProvider<Map<String, DateTime>>((
  ref,
) async* {
  final repo = await ref.watch(userDataRepositoryProvider.future);
  yield* repo.watchAchievements();
});

/// Destaques, notas e favoritos de um capítulo (livro, capítulo).
final chapterMarksProvider = StreamProvider.autoDispose
    .family<VerseMarks, (int, int)>((ref, arg) async* {
      final repo = await ref.watch(userDataRepositoryProvider.future);
      yield* repo.watchChapterMarks(arg.$1, arg.$2);
    });

/// Capítulos lidos de um livro.
final readChaptersOfBookProvider = StreamProvider.autoDispose
    .family<Set<int>, int>((ref, book) async* {
      final repo = await ref.watch(userDataRepositoryProvider.future);
      yield* repo.watchReadChaptersOfBook(book);
    });

/// Destaques, notas ou favoritos para as listas da aba Eu.
final marksListProvider = StreamProvider.autoDispose
    .family<List<MarkEntry>, MarkKind>((ref, kind) async* {
      final repo = await ref.watch(userDataRepositoryProvider.future);
      yield* repo.watchMarks(kind);
    });
