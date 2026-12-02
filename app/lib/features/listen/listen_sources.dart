import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/bible/books.dart';
import '../../core/bible/chapter_nav.dart';
import '../../data/content/bible_repository.dart';
import '../progress/progress_providers.dart';
import '../reader/reader_providers.dart';
import 'read_aloud_controller.dart';

/// Falas de um capítulo: o título e um item por bloco (18-19 é um só).
List<Utterance> chapterUtterances(
  String bookName,
  int chapter,
  List<Verse> verses,
) => [
  Utterance(id: 'titulo', text: '$bookName, capítulo $chapter.'),
  for (final v in verses) Utterance(id: 'v${v.verse}', text: v.text),
];

/// `cap:<livro>:<capítulo>`.
String chapterSourceId(ChapterPos p) => 'cap:${p.book}:${p.chapter}';

/// O versículo sendo falado agora no leitor, se a fonte é um capítulo.
final listeningVerseProvider = Provider<({ChapterPos pos, int verse})?>((ref) {
  final s = ref.watch(readAloudProvider);
  final source = s.sourceId, current = s.currentId;
  if (!s.active || source == null || current == null) return null;
  if (!source.startsWith('cap:') || !current.startsWith('v')) return null;
  final parts = source.split(':');
  final verse = int.tryParse(current.substring(1));
  if (parts.length != 3 || verse == null) return null;
  return (
    pos: ChapterPos(int.parse(parts[1]), int.parse(parts[2])),
    verse: verse,
  );
});

/// Lê [pos] em voz alta na tradução atual. No fim, marca o capítulo como
/// lido (conta a sequência) e segue para o próximo, até Apocalipse 22.
Future<void> listenToChapter(Ref ref, ChapterPos pos) async {
  final bible = await ref.read(bibleRepositoryProvider.future);
  final translation = await ref.read(currentTranslationProvider.future);
  final verses = await bible.chapter(translation.id, pos);
  final book = bookByNumber(pos.book);
  await ref
      .read(readAloudProvider.notifier)
      .play(
        sourceId: chapterSourceId(pos),
        title: '${book.name} ${pos.chapter}',
        items: chapterUtterances(book.name, pos.chapter, verses),
        onFinished: () async {
          final service = await ref.read(progressServiceProvider.future);
          await service.completeChapter(pos);
          final next = nextChapter(pos);
          if (next != null) await listenToChapter(ref, next);
        },
      );
}

/// Atalho para widgets: `ref.read(listenActionsProvider).chapter(pos)`.
class ListenActions {
  ListenActions(this._ref);
  final Ref _ref;
  Future<void> chapter(ChapterPos pos) => listenToChapter(_ref, pos);
}

final listenActionsProvider = Provider<ListenActions>(ListenActions.new);
