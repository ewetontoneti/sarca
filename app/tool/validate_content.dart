// Confere o conteúdo editorial contra a Bíblia embutida. A geração do app
// (Gradle preBuild) roda isto e para se houver erro.
//
// Uso (na pasta app/): dart run tool/validate_content.dart [--require-all]
import 'dart:convert';
import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

import 'content/content_validator.dart';

const contentDir = 'assets/content/pt';
const bibleDb = 'assets/db/biblia.sqlite';

Map<String, Object?> readJson(String path) =>
    (jsonDecode(File(path).readAsStringSync()) as Map).cast<String, Object?>();

/// Arquivo ainda não criado conta como vazio.
Map<String, Object?> readJsonOrEmpty(String path) =>
    File(path).existsSync() ? readJson(path) : {};

List<Object?> readListOrEmpty(String path) => File(path).existsSync()
    ? (jsonDecode(File(path).readAsStringSync()) as List)
    : const [];

/// Erros do conteúdo real (usado aqui e no teste do conteúdo real).
List<ContentError> validateRealContent({bool requireAll = false}) {
  final db = sqlite3.open(bibleDb, mode: OpenMode.readOnly);
  try {
    final stmt = db.prepare(
      'SELECT verse, text FROM verses WHERE translation = ? AND book = ? '
      'AND chapter = ? AND verse <= ? AND verse_end >= ? LIMIT 1',
    );
    ({int verse, String text})? lookup(String tr, int b, int c, int v) {
      final rows = stmt.select([tr, b, c, v, v]);
      if (rows.isEmpty) return null;
      final r = rows.first;
      return (verse: r['verse'] as int, text: r['text'] as String);
    }

    return validateContent(
      devotionals: readJson('$contentDir/devocionais.json'),
      versesOfDay: readJson('$contentDir/versiculos_do_dia.json'),
      lookup: lookup,
      specialDevotionals: readJsonOrEmpty(
        '$contentDir/devocionais_especiais.json',
      ),
      spurgeon: readJsonOrEmpty('$contentDir/spurgeon.json'),
      topicalPlans: readListOrEmpty('$contentDir/planos_tematicos.json'),
      contextNotes: readJsonOrEmpty('$contentDir/notas_contexto.json'),
      requireAll: requireAll,
    );
  } finally {
    db.close();
  }
}

void main(List<String> args) {
  final errors = validateRealContent(
    requireAll: args.contains('--require-all'),
  );
  if (errors.isNotEmpty) {
    for (final e in errors) {
      stderr.writeln(e);
    }
    stderr.writeln('Conteúdo com ${errors.length} erro(s).');
    exit(1);
  }
  final devos = readJson('$contentDir/devocionais.json').length;
  final verses = readJson('$contentDir/versiculos_do_dia.json').length;
  stdout.writeln('Conteúdo OK: $devos devocionais, $verses versículos do dia');
}
