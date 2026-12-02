import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

import 'cross_refs.dart';
import 'vpl_parser.dart';

class TranslationInfo {
  const TranslationInfo({
    required this.id,
    required this.name,
    required this.shortName,
    required this.license,
    required this.attribution,
    required this.sourceUrl,
    required this.sort,
  });
  final String id, name, shortName, license, attribution, sourceUrl;
  final int sort;
}

const kBlivreInfo = TranslationInfo(
  id: 'blivre',
  name: 'Bíblia Livre',
  shortName: 'BLIVRE',
  license:
      'Creative Commons Atribuição 3.0 Brasil (CC BY 3.0 BR) — '
      'http://creativecommons.org/licenses/by/3.0/br/',
  attribution:
      'Bíblia Livre, atualizada a partir da tradução de 1819 de João '
      'Ferreira de Almeida (Textus Receptus). Copyright © 2018 Diego Santos, '
      'Mario Sérgio e Marco Teles. https://sites.google.com/site/biblialivre/',
  sourceUrl: 'https://ebible.org/porbr2018/',
  sort: 1,
);

const kNbvInfo = TranslationInfo(
  id: 'nbv',
  name: 'Biblica® Open Nova Bíblia Viva™',
  shortName: 'NBV',
  license:
      'Creative Commons Atribuição-CompartilhaIgual 4.0 Internacional '
      '(CC BY-SA 4.0) — https://creativecommons.org/licenses/by-sa/4.0/',
  attribution:
      'Biblica® Open Nova Bíblia Viva™. Copyright © 2007, 2010 by Biblica, '
      'Inc. “Biblica” é uma marca registrada na Oficina de Patentes e Marcas '
      'dos Estados Unidos por Biblica, Inc. Usado com permissão. The original '
      'Work by its copyright holders is available for free at www.biblica.com '
      'and open.bible.',
  sourceUrl: 'https://ebible.org/details.php?id=poronbv',
  sort: 2,
);

const _schema = '''
CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT NOT NULL);
CREATE TABLE translations(id TEXT PRIMARY KEY, name TEXT NOT NULL, short_name TEXT NOT NULL,
  license TEXT NOT NULL, attribution TEXT NOT NULL, source_url TEXT NOT NULL, sort INTEGER NOT NULL);
CREATE TABLE verses(id INTEGER PRIMARY KEY, translation TEXT NOT NULL, book INTEGER NOT NULL,
  chapter INTEGER NOT NULL, verse INTEGER NOT NULL, verse_end INTEGER NOT NULL, text TEXT NOT NULL,
  UNIQUE(translation, book, chapter, verse));
CREATE VIRTUAL TABLE verses_fts USING fts5(text, content='verses', content_rowid='id',
  tokenize='unicode61 remove_diacritics 2');
CREATE TABLE cross_refs(book INTEGER NOT NULL, chapter INTEGER NOT NULL, verse INTEGER NOT NULL,
  to_book INTEGER NOT NULL, to_chapter INTEGER NOT NULL, to_verse_start INTEGER NOT NULL,
  to_verse_end INTEGER NOT NULL, votes INTEGER NOT NULL, rank INTEGER NOT NULL);
CREATE INDEX cross_refs_from ON cross_refs(book, chapter, verse);
''';

/// Escreve o banco de conteúdo somente leitura. Apaga [path] se já existir.
void writeBibleDb(
  String path,
  Map<TranslationInfo, List<ParsedVerse>> data, {
  required int contentVersion,
  List<CrossRef> crossRefs = const [],
}) {
  final f = File(path);
  if (f.existsSync()) f.deleteSync();
  final db = sqlite3.open(path);
  try {
    db.execute(_schema);
    // O app abre com drift (schemaVersion 1); já gravado aqui, o drift não
    // precisa escrever no banco copiado.
    db.execute('PRAGMA user_version = 1');
    db.execute('BEGIN');
    db.execute("INSERT INTO meta VALUES ('schema_version', '1')");
    db.execute("INSERT INTO meta VALUES ('content_version', ?)", [
      '$contentVersion',
    ]);
    final tStmt = db.prepare('INSERT INTO translations VALUES (?,?,?,?,?,?,?)');
    final vStmt = db.prepare(
      'INSERT INTO verses(translation, book, chapter, verse, verse_end, text) '
      'VALUES (?,?,?,?,?,?)',
    );
    for (final MapEntry(key: t, value: verses) in data.entries) {
      tStmt.execute([
        t.id,
        t.name,
        t.shortName,
        t.license,
        t.attribution,
        t.sourceUrl,
        t.sort,
      ]);
      for (final v in verses) {
        vStmt.execute([t.id, v.book, v.chapter, v.verse, v.verseEnd, v.text]);
      }
    }
    final xStmt = db.prepare(
      'INSERT INTO cross_refs VALUES (?,?,?,?,?,?,?,?,?)',
    );
    for (final x in crossRefs) {
      xStmt.execute([
        x.book,
        x.chapter,
        x.verse,
        x.toBook,
        x.toChapter,
        x.toStart,
        x.toEnd,
        x.votes,
        x.rank,
      ]);
    }
    xStmt.close();
    tStmt.close();
    vStmt.close();
    // `id INTEGER PRIMARY KEY` é fixo: o VACUUM não renumera e o FTS continua
    // apontando para o versículo certo.
    db.execute("INSERT INTO verses_fts(verses_fts) VALUES('rebuild')");
    db.execute('COMMIT');
    db.execute("INSERT INTO verses_fts(verses_fts) VALUES('optimize')");
    db.execute('VACUUM');
  } finally {
    db.close();
  }
}
