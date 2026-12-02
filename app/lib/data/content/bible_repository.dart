import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/bible/bible_ref.dart';
import '../../core/bible/chapter_nav.dart';
import 'content_database.dart';
import 'content_db_installer.dart';

class Translation {
  const Translation({
    required this.id,
    required this.name,
    required this.shortName,
    required this.license,
    required this.attribution,
    required this.sourceUrl,
  });
  final String id, name, shortName, license, attribution, sourceUrl;
}

class Verse {
  const Verse(this.verse, this.verseEnd, this.text);
  final int verse, verseEnd;
  final String text;

  /// "16" ou "18-19".
  String get label => verseEnd == verse ? '$verse' : '$verse-$verseEnd';
}

/// Marcadores dos termos encontrados em [SearchHit.snippet].
const kHitStart = '\u0002';
const kHitEnd = '\u0003';

class SearchHit {
  const SearchHit(
    this.translationId,
    this.book,
    this.chapter,
    this.verse,
    this.snippet, {
    int? verseEnd,
  }) : verseEnd = verseEnd ?? verse;
  final String translationId;
  final int book, chapter, verse;

  /// Último versículo coberto (maior que [verse] num versículo combinado).
  final int verseEnd;

  /// Texto do versículo com os termos entre [kHitStart] e [kHitEnd].
  final String snippet;
}

/// Máximo de resultados devolvidos ("fé" tem 238 na Bíblia Livre;
/// Hebreus 11:1 precisa aparecer).
const kSearchLimit = 500;

typedef SearchResult = ({int total, List<SearchHit> hits});

final _nonWord = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

/// Transforma o que a pessoa digitou numa consulta FTS5 segura: cada palavra
/// vira um termo exato entre aspas (`"luz"`). Com [prefixLast], a última
/// palavra, se tiver 3 letras ou mais, vira prefixo (`"cho"*`), para achar
/// enquanto a pessoa ainda digita. Devolve null se não sobrar nenhuma palavra.
String? ftsQuery(String input, {bool prefixLast = false}) {
  final tokens = input
      .split(_nonWord)
      .where((t) => t.isNotEmpty)
      .take(12)
      .toList();
  if (tokens.isEmpty) return null;
  final parts = [for (final t in tokens) '"$t"'];
  if (prefixLast && tokens.last.length >= 3) parts.last = '${parts.last}*';
  return parts.join(' ');
}

class BibleRepository {
  BibleRepository(this._db);
  final ContentDatabase _db;

  Future<List<Translation>> translations() async {
    final rows = await _db
        .customSelect('SELECT * FROM translations ORDER BY sort')
        .get();
    return [
      for (final r in rows)
        Translation(
          id: r.read<String>('id'),
          name: r.read<String>('name'),
          shortName: r.read<String>('short_name'),
          license: r.read<String>('license'),
          attribution: r.read<String>('attribution'),
          sourceUrl: r.read<String>('source_url'),
        ),
    ];
  }

  Future<List<Verse>> chapter(String translationId, ChapterPos pos) async {
    final rows = await _db
        .customSelect(
          'SELECT verse, verse_end, text FROM verses '
          'WHERE translation = ? AND book = ? AND chapter = ? ORDER BY verse',
          variables: [
            Variable.withString(translationId),
            Variable.withInt(pos.book),
            Variable.withInt(pos.chapter),
          ],
        )
        .get();
    return [
      for (final r in rows)
        Verse(
          r.read<int>('verse'),
          r.read<int>('verse_end'),
          r.read<String>('text'),
        ),
    ];
  }

  /// Referências cruzadas do versículo (OpenBible.info), as mais votadas
  /// primeiro. Lista vazia se não houver.
  Future<List<BibleRef>> crossRefs(int book, int chapter, int verse) async {
    final rows = await _db
        .customSelect(
          'SELECT to_book, to_chapter, to_verse_start, to_verse_end '
          'FROM cross_refs WHERE book = ? AND chapter = ? AND verse = ? '
          'ORDER BY rank',
          variables: [
            Variable.withInt(book),
            Variable.withInt(chapter),
            Variable.withInt(verse),
          ],
        )
        .get();
    return [
      for (final r in rows)
        BibleRef(
          r.read<int>('to_book'),
          r.read<int>('to_chapter'),
          r.read<int>('to_verse_start'),
          r.read<int>('to_verse_end'),
        ),
    ];
  }

  /// Verdadeiro se todos os versículos de [ref] existem (contando os combinados).
  /// Sem versículo, basta o capítulo ter texto.
  Future<bool> verseExists(String translationId, BibleRef ref) async {
    final verses = await chapter(
      translationId,
      ChapterPos(ref.book, ref.chapter),
    );
    final vs = ref.verseStart;
    if (vs == null) return verses.isNotEmpty;
    final covered = <int>{
      for (final v in verses)
        for (var n = v.verse; n <= v.verseEnd; n++) n,
    };
    for (var n = vs; n <= (ref.verseEnd ?? vs); n++) {
      if (!covered.contains(n)) return false;
    }
    return true;
  }

  /// Busca palavras exatas (sem acento nem caixa). Se não houver nenhum
  /// resultado, tenta de novo com a última palavra como prefixo, para quem
  /// ainda está digitando ("jesus chor"). Assim "fé" não traz "fez" e "amor"
  /// não traz "amorreus".
  Future<SearchResult> search(
    String translationId,
    String query, {
    int limit = kSearchLimit,
  }) async {
    final exact = await _search(translationId, ftsQuery(query), limit);
    if (exact.total > 0) return exact;
    final prefix = ftsQuery(query, prefixLast: true);
    if (prefix == null || prefix == ftsQuery(query)) return exact;
    return _search(translationId, prefix, limit);
  }

  Future<SearchResult> _search(
    String translationId,
    String? match,
    int limit,
  ) async {
    if (match == null) return (total: 0, hits: <SearchHit>[]);
    const from =
        'FROM verses_fts JOIN verses v ON v.rowid = verses_fts.rowid '
        'WHERE verses_fts MATCH ? AND v.translation = ?';
    final vars = [
      Variable.withString(match),
      Variable.withString(translationId),
    ];
    final total = await _db
        .customSelect('SELECT count(*) AS c $from', variables: vars)
        .getSingle();
    final rows = await _db
        .customSelect(
          'SELECT v.translation, v.book, v.chapter, v.verse, v.verse_end, '
          "highlight(verses_fts, 0, char(2), char(3)) AS snip $from "
          'ORDER BY v.book, v.chapter, v.verse LIMIT ?',
          variables: [...vars, Variable.withInt(limit)],
        )
        .get();
    return (
      total: total.read<int>('c'),
      hits: [
        for (final r in rows)
          SearchHit(
            r.read<String>('translation'),
            r.read<int>('book'),
            r.read<int>('chapter'),
            r.read<int>('verse'),
            r.read<String>('snip'),
            verseEnd: r.read<int>('verse_end'),
          ),
      ],
    );
  }
}

/// Instala (se preciso) e abre o banco de conteúdo num isolate separado.
final contentDatabaseProvider = FutureProvider<ContentDatabase>((ref) async {
  final dir = await getApplicationSupportDirectory();
  final file = await ContentDbInstaller(
    loadAsset: rootBundle.load,
    targetDir: dir,
  ).ensureInstalled();
  final db = ContentDatabase(NativeDatabase.createInBackground(file));
  ref.onDispose(db.close);
  return db;
});

final bibleRepositoryProvider = FutureProvider<BibleRepository>(
  (ref) async =>
      BibleRepository(await ref.watch(contentDatabaseProvider.future)),
);
