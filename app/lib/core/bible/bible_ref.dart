import 'books.dart';

/// Referência bíblica: livro, capítulo e, opcionalmente, um intervalo de versículos.
class BibleRef {
  const BibleRef(this.book, this.chapter, this.verseStart, this.verseEnd);
  final int book;
  final int chapter;
  final int? verseStart;
  final int? verseEnd;

  @override
  bool operator ==(Object other) =>
      other is BibleRef &&
      other.book == book &&
      other.chapter == chapter &&
      other.verseStart == verseStart &&
      other.verseEnd == verseEnd;

  @override
  int get hashCode => Object.hash(book, chapter, verseStart, verseEnd);

  @override
  String toString() => 'BibleRef($book, $chapter, $verseStart, $verseEnd)';
}

/// "João 3", "João 3:16" ou "João 3:16-18".
String format(BibleRef r) {
  final name = bookByNumber(r.book).name;
  final vs = r.verseStart;
  if (vs == null) return '$name ${r.chapter}';
  final ve = r.verseEnd;
  if (ve == null || ve == vs) return '$name ${r.chapter}:$vs';
  return '$name ${r.chapter}:$vs-$ve';
}

const _accents = {
  'á': 'a',
  'à': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'é': 'e',
  'ê': 'e',
  'è': 'e',
  'ë': 'e',
  'í': 'i',
  'î': 'i',
  'ì': 'i',
  'ï': 'i',
  'ó': 'o',
  'ô': 'o',
  'õ': 'o',
  'ò': 'o',
  'ö': 'o',
  'ú': 'u',
  'û': 'u',
  'ù': 'u',
  'ü': 'u',
  'ç': 'c',
};

/// Remove acentos de texto em minúsculas.
String removeAccents(String s) =>
    s.split('').map((c) => _accents[c] ?? c).join();

String _key(String s) => s.toLowerCase().replaceAll(' ', '');

final List<(String, Book)> _exactKeys = [
  for (final b in kBooks) ...[(_key(b.name), b), (_key(b.abbrev), b)],
];

final List<(String, Book)> _plainKeys = [
  for (final (k, b) in _exactKeys) (removeAccents(k), b),
];

/// Acentuado exato primeiro; depois sem acento, em ordem canônica.
/// Assim "jó" é Jó, e "jo" é João (abreviação exata).
Book? _findBook(String key) {
  for (final (k, b) in _exactKeys) {
    if (k == key) return b;
  }
  final plain = removeAccents(key);
  for (final (k, b) in _plainKeys) {
    if (k == plain) return b;
  }
  return null;
}

final _refPattern = RegExp(
  r'^([1-3])?\s*(\p{L}+)\.?\s*(\d+)(?:\s*[:. ]\s*(\d+)(?:\s*-\s*(\d+))?)?$',
  unicode: true,
);

/// Interpreta textos como "Jo 3:16", "joão 3.16-18", "1 Jo 4:8" ou "Sl 23".
/// Devolve null se não for uma referência ou se o capítulo não existir.
/// A existência do versículo depende do banco e não é checada aqui.
BibleRef? parseReference(String input) {
  final text = input.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  final m = _refPattern.firstMatch(text);
  if (m == null) return null;
  final book = _findBook('${m[1] ?? ''}${m[2]}');
  if (book == null) return null;
  final chapter = int.parse(m[3]!);
  if (chapter < 1 || chapter > book.chapters) return null;
  if (m[4] == null) return BibleRef(book.number, chapter, null, null);
  final vs = int.parse(m[4]!);
  final ve = m[5] == null ? vs : int.parse(m[5]!);
  if (vs < 1 || ve < vs) return null;
  return BibleRef(book.number, chapter, vs, ve);
}
