import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/bible/bible_ref.dart';
import '../../core/bible/chapter_nav.dart';
import '../../data/content/bible_repository.dart';
import '../settings/reader_settings.dart';

/// Traduções disponíveis no banco, em ordem.
final translationsProvider = FutureProvider<List<Translation>>((ref) async {
  final repo = await ref.watch(bibleRepositoryProvider.future);
  return repo.translations();
});

/// Tradução em uso: a salva nas preferências, ou a primeira do banco
/// se a salva não existir (ex.: banco novo sem aquela tradução).
final currentTranslationProvider = FutureProvider<Translation>((ref) async {
  final list = await ref.watch(translationsProvider.future);
  final id = ref.watch(readerSettingsProvider.select((s) => s.translationId));
  return list.firstWhere((t) => t.id == id, orElse: () => list.first);
});

/// Versículos de um capítulo numa tradução.
final chapterVersesProvider = FutureProvider.autoDispose
    .family<List<Verse>, (String, ChapterPos)>((ref, arg) async {
      final repo = await ref.watch(bibleRepositoryProvider.future);
      return repo.chapter(arg.$1, arg.$2);
    });

/// Segunda tradução do modo lado a lado, ou null se desligado, inexistente
/// no banco ou igual à principal.
final parallelTranslationProvider = FutureProvider<Translation?>((ref) async {
  final list = await ref.watch(translationsProvider.future);
  final main = await ref.watch(currentTranslationProvider.future);
  final id = ref.watch(
    readerSettingsProvider.select((s) => s.parallelTranslationId),
  );
  if (id == null || id == main.id) return null;
  return list.where((t) => t.id == id).firstOrNull;
});

/// Versículo a destacar ao abrir um capítulo (vindo da busca).
typedef VerseTarget = ({ChapterPos pos, int verse});

class PendingVerseNotifier extends Notifier<VerseTarget?> {
  @override
  VerseTarget? build() => null;

  void set(ChapterPos pos, int verse) => state = (pos: pos, verse: verse);
  void clear() => state = null;
}

final pendingVerseProvider =
    NotifierProvider<PendingVerseNotifier, VerseTarget?>(
      PendingVerseNotifier.new,
    );

/// Resultado da busca de [query] na tradução [translationId].
final searchResultsProvider = FutureProvider.autoDispose
    .family<SearchResult, (String, String)>((ref, arg) async {
      final repo = await ref.watch(bibleRepositoryProvider.future);
      return repo.search(arg.$1, arg.$2);
    });

/// Se a referência existe na tradução (para avisar "Jo 3:99").
final verseExistsProvider = FutureProvider.autoDispose
    .family<bool, (String, BibleRef)>((ref, arg) async {
      final repo = await ref.watch(bibleRepositoryProvider.future);
      return repo.verseExists(arg.$1, arg.$2);
    });

/// De onde o leitor foi aberto (busca ou lista de marcas): o leitor mostra
/// uma seta para voltar a essa rota. Nulo quando aberto pela aba.
class ReaderReturnNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String route) => state = route;
  void clear() => state = null;
}

final readerReturnProvider = NotifierProvider<ReaderReturnNotifier, String?>(
  ReaderReturnNotifier.new,
);

/// Último texto buscado: ao voltar do leitor, a busca reaparece igual.
class LastSearchNotifier extends Notifier<String> {
  @override
  String build() => '';

  void set(String q) => state = q;
}

final lastSearchProvider = NotifierProvider<LastSearchNotifier, String>(
  LastSearchNotifier.new,
);
