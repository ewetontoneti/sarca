import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/bible/bible_ref.dart';
import '../../core/bible/books.dart';
import '../../core/bible/chapter_nav.dart';
import '../../core/content/devotional.dart';
import '../../data/content/bible_repository.dart';
import '../progress/progress_providers.dart';
import '../reader/reader_providers.dart';
import '../settings/reader_settings.dart';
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

/// Referência para ser falada: "João 3, versículo 16",
/// "Lamentações 3, versículos 22 e 23", "Salmos 23, versículos 1 a 6".
String spokenRef(BibleRef r) {
  final head = '${bookByNumber(r.book).name} ${r.chapter}';
  final vs = r.verseStart, ve = r.verseEnd;
  if (vs == null) return head;
  if (ve == null || ve == vs) return '$head, versículo $vs';
  final sep = ve == vs + 1 ? 'e' : 'a';
  return '$head, versículos $vs $sep $ve';
}

/// Falas do devocional: título, versículo-chave com a referência por
/// extenso, parágrafos, aplicação e oração.
List<Utterance> devotionalUtterances(Devotional d) {
  final r = parseReference(d.verse.ref);
  return [
    Utterance(id: 'titulo', text: d.title),
    Utterance(
      id: 'versiculo',
      text: r == null ? d.verse.text : '${d.verse.text} ${spokenRef(r)}.',
    ),
    for (var i = 0; i < d.body.length; i++)
      Utterance(id: 'p$i', text: d.body[i]),
    Utterance(id: 'aplicacao', text: 'Aplicação. ${d.application}'),
    Utterance(id: 'oracao', text: 'Oração. ${d.prayer}'),
  ];
}

/// `dev:<MM-DD>`.
String devotionalSourceId(String monthDay) => 'dev:$monthDay';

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
          if (next == null) return;
          // A aba Hoje e o leitor acompanham o capítulo que está tocando.
          ref.read(readerSettingsProvider.notifier).setLastPosition(next);
          await listenToChapter(ref, next);
        },
      );
}

/// Lê o devocional de [monthDay] ('MM-DD'). Ouvir até o fim não marca como
/// lido: a pessoa ainda toca em "Concluí".
Future<void> listenToDevotional(Ref ref, String monthDay, Devotional d) => ref
    .read(readAloudProvider.notifier)
    .play(
      sourceId: devotionalSourceId(monthDay),
      title: d.title,
      items: devotionalUtterances(d),
    );

/// Se [sourceId] está tocando, pausa; se está pausada, continua; senão
/// chama [start].
Future<void> toggleListen(
  Ref ref,
  String sourceId,
  Future<void> Function() start,
) {
  final c = ref.read(readAloudProvider.notifier);
  final s = ref.read(readAloudProvider);
  if (s.sourceId == sourceId && s.status == ListenStatus.playing) {
    return c.pause();
  }
  if (s.sourceId == sourceId && s.status == ListenStatus.paused) {
    return c.resume();
  }
  return start();
}

/// Atalho para widgets: `ref.read(listenActionsProvider).chapter(pos)`.
class ListenActions {
  ListenActions(this._ref);
  final Ref _ref;
  Future<void> chapter(ChapterPos pos) => listenToChapter(_ref, pos);

  /// Toca, pausa ou continua o capítulo [pos].
  Future<void> toggleChapter(ChapterPos pos) =>
      toggleListen(_ref, chapterSourceId(pos), () => chapter(pos));

  /// Toca, pausa ou continua o devocional de [monthDay].
  Future<void> toggleDevotional(String monthDay, Devotional d) => toggleListen(
    _ref,
    devotionalSourceId(monthDay),
    () => listenToDevotional(_ref, monthDay, d),
  );
}

final listenActionsProvider = Provider<ListenActions>(ListenActions.new);
