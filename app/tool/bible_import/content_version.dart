import 'db_writer.dart';
import 'vpl_parser.dart';

/// Impressão digital (FNV-1a 64 bits, em hex) de todo o conteúdo que vai para
/// o banco: traduções e versículos, em ordem estável (pelo `sort`).
String contentHash(Map<TranslationInfo, List<ParsedVerse>> data) {
  var h = 0xcbf29ce484222325;
  const prime = 0x100000001b3;
  void add(String s) {
    for (final unit in s.codeUnits) {
      h ^= unit;
      h = (h * prime) & 0xFFFFFFFFFFFFFFFF;
    }
    h ^= 0x1f; // separador
    h = (h * prime) & 0xFFFFFFFFFFFFFFFF;
  }

  final entries = data.entries.toList()
    ..sort((a, b) => a.key.sort.compareTo(b.key.sort));
  for (final MapEntry(key: t, value: verses) in entries) {
    for (final s in [
      t.id,
      t.name,
      t.shortName,
      t.license,
      t.attribution,
      t.sourceUrl,
    ]) {
      add(s);
    }
    for (final v in verses) {
      add('${v.book}:${v.chapter}:${v.verse}-${v.verseEnd} ${v.text}');
    }
  }
  return h.toUnsigned(64).toRadixString(16).padLeft(16, '0');
}

/// Versão do banco a gravar: sobe 1 quando o conteúdo mudou, senão mantém.
/// Assim quem já instalou o app sempre recebe a Bíblia nova numa atualização.
int nextContentVersion(int oldVersion, String? oldHash, String newHash) =>
    oldHash == newHash ? oldVersion : oldVersion + 1;
