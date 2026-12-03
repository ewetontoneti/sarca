import 'package:sarca/core/bible/bible_ref.dart';
import 'package:sarca/core/bible/books.dart';
import 'package:sarca/core/bible/chapter_nav.dart';
import 'package:sarca/data/content/bible_repository.dart';

const kFakeBlivre = Translation(
  id: 'blivre',
  name: 'Bíblia Livre',
  shortName: 'BLIVRE',
  license: 'Creative Commons Atribuição 3.0 Brasil (CC BY 3.0 BR)',
  attribution: 'Copyright © 2018 Diego Santos, Mario Sérgio e Marco Teles.',
  sourceUrl: 'https://ebible.org/porbr2018/',
);

const kFakeNbv = Translation(
  id: 'nbv',
  name: 'Nova Bíblia Viva',
  shortName: 'NBV',
  license:
      'Creative Commons Atribuição-CompartilhaIgual 4.0 Internacional (CC BY-SA 4.0)',
  attribution: 'Copyright © 2007, 2010 by Biblica, Inc.',
  sourceUrl: 'https://ebible.org/details.php?id=poronbv',
);

/// Repositório falso: todo capítulo tem [versesPerChapter] versículos com texto
/// `Livro cap:v tradução`. Pode ser trocado por capítulos específicos.
class FakeBibleRepository implements BibleRepository {
  FakeBibleRepository({
    this.translationList = const [kFakeBlivre, kFakeNbv],
    this.versesPerChapter = 5,
    this.searchResult,
  });

  final List<Translation> translationList;
  final int versesPerChapter;
  final Map<String, List<Verse>> custom = {};
  SearchResult? searchResult;
  final List<String> searches = [];
  bool failChapters = false;
  bool failSearch = false;

  /// Versículos que não existem, no formato "livro cap vers".
  final Set<String> missingVerses = {};

  void setChapter(String t, ChapterPos p, List<Verse> verses) =>
      custom['$t ${p.book} ${p.chapter}'] = verses;

  /// Referências cruzadas por versículo, no formato "livro cap vers".
  final Map<String, List<BibleRef>> crossRefMap = {};

  @override
  Future<List<BibleRef>> crossRefs(int book, int chapter, int verse) async {
    if (failCrossRefs) throw StateError('banco ilegível');
    return crossRefMap['$book $chapter $verse'] ?? const [];
  }

  /// As referências cruzadas falham (banco ilegível).
  bool failCrossRefs = false;

  @override
  Future<List<Translation>> translations() async => translationList;

  @override
  Future<List<Verse>> chapter(String translationId, ChapterPos pos) async {
    if (failChapters) throw StateError('falha simulada');
    final c = custom['$translationId ${pos.book} ${pos.chapter}'];
    if (c != null) return c;
    final name = bookByNumber(pos.book).name;
    return [
      for (var v = 1; v <= versesPerChapter; v++)
        Verse(v, v, '$name ${pos.chapter}:$v $translationId'),
    ];
  }

  @override
  Future<bool> verseExists(String translationId, BibleRef ref) async =>
      !missingVerses.contains('${ref.book} ${ref.chapter} ${ref.verseStart}');

  @override
  Future<SearchResult> search(
    String translationId,
    String query, {
    int limit = 200,
  }) async {
    if (failSearch) throw StateError('falha simulada na busca');
    searches.add(query);
    return searchResult ?? (total: 0, hits: <SearchHit>[]);
  }
}
