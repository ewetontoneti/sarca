/// Catálogo dos 66 livros do cânon protestante, em ordem canônica.
/// Dart puro: também é usado pelos scripts de `tool/`.
class Book {
  const Book(this.number, this.usfm, this.name, this.abbrev, this.chapters);

  /// 1..66
  final int number;
  final String usfm;
  final String name;
  final String abbrev;
  final int chapters;

  bool get isNewTestament => number >= 40;
}

const List<Book> kBooks = [
  Book(1, 'GEN', 'Gênesis', 'Gn', 50),
  Book(2, 'EXO', 'Êxodo', 'Êx', 40),
  Book(3, 'LEV', 'Levítico', 'Lv', 27),
  Book(4, 'NUM', 'Números', 'Nm', 36),
  Book(5, 'DEU', 'Deuteronômio', 'Dt', 34),
  Book(6, 'JOS', 'Josué', 'Js', 24),
  Book(7, 'JDG', 'Juízes', 'Jz', 21),
  Book(8, 'RUT', 'Rute', 'Rt', 4),
  Book(9, '1SA', '1 Samuel', '1Sm', 31),
  Book(10, '2SA', '2 Samuel', '2Sm', 24),
  Book(11, '1KI', '1 Reis', '1Rs', 22),
  Book(12, '2KI', '2 Reis', '2Rs', 25),
  Book(13, '1CH', '1 Crônicas', '1Cr', 29),
  Book(14, '2CH', '2 Crônicas', '2Cr', 36),
  Book(15, 'EZR', 'Esdras', 'Ed', 10),
  Book(16, 'NEH', 'Neemias', 'Ne', 13),
  Book(17, 'EST', 'Ester', 'Et', 10),
  Book(18, 'JOB', 'Jó', 'Jó', 42),
  Book(19, 'PSA', 'Salmos', 'Sl', 150),
  Book(20, 'PRO', 'Provérbios', 'Pv', 31),
  Book(21, 'ECC', 'Eclesiastes', 'Ec', 12),
  Book(22, 'SNG', 'Cânticos', 'Ct', 8),
  Book(23, 'ISA', 'Isaías', 'Is', 66),
  Book(24, 'JER', 'Jeremias', 'Jr', 52),
  Book(25, 'LAM', 'Lamentações', 'Lm', 5),
  Book(26, 'EZK', 'Ezequiel', 'Ez', 48),
  Book(27, 'DAN', 'Daniel', 'Dn', 12),
  Book(28, 'HOS', 'Oseias', 'Os', 14),
  Book(29, 'JOL', 'Joel', 'Jl', 3),
  Book(30, 'AMO', 'Amós', 'Am', 9),
  Book(31, 'OBA', 'Obadias', 'Ob', 1),
  Book(32, 'JON', 'Jonas', 'Jn', 4),
  Book(33, 'MIC', 'Miqueias', 'Mq', 7),
  Book(34, 'NAM', 'Naum', 'Na', 3),
  Book(35, 'HAB', 'Habacuque', 'Hc', 3),
  Book(36, 'ZEP', 'Sofonias', 'Sf', 3),
  Book(37, 'HAG', 'Ageu', 'Ag', 2),
  Book(38, 'ZEC', 'Zacarias', 'Zc', 14),
  Book(39, 'MAL', 'Malaquias', 'Ml', 4),
  Book(40, 'MAT', 'Mateus', 'Mt', 28),
  Book(41, 'MRK', 'Marcos', 'Mc', 16),
  Book(42, 'LUK', 'Lucas', 'Lc', 24),
  Book(43, 'JHN', 'João', 'Jo', 21),
  Book(44, 'ACT', 'Atos', 'At', 28),
  Book(45, 'ROM', 'Romanos', 'Rm', 16),
  Book(46, '1CO', '1 Coríntios', '1Co', 16),
  Book(47, '2CO', '2 Coríntios', '2Co', 13),
  Book(48, 'GAL', 'Gálatas', 'Gl', 6),
  Book(49, 'EPH', 'Efésios', 'Ef', 6),
  Book(50, 'PHP', 'Filipenses', 'Fp', 4),
  Book(51, 'COL', 'Colossenses', 'Cl', 4),
  Book(52, '1TH', '1 Tessalonicenses', '1Ts', 5),
  Book(53, '2TH', '2 Tessalonicenses', '2Ts', 3),
  Book(54, '1TI', '1 Timóteo', '1Tm', 6),
  Book(55, '2TI', '2 Timóteo', '2Tm', 4),
  Book(56, 'TIT', 'Tito', 'Tt', 3),
  Book(57, 'PHM', 'Filemom', 'Fm', 1),
  Book(58, 'HEB', 'Hebreus', 'Hb', 13),
  Book(59, 'JAS', 'Tiago', 'Tg', 5),
  Book(60, '1PE', '1 Pedro', '1Pe', 5),
  Book(61, '2PE', '2 Pedro', '2Pe', 3),
  Book(62, '1JN', '1 João', '1Jo', 5),
  Book(63, '2JN', '2 João', '2Jo', 1),
  Book(64, '3JN', '3 João', '3Jo', 1),
  Book(65, 'JUD', 'Judas', 'Jd', 1),
  Book(66, 'REV', 'Apocalipse', 'Ap', 22),
];

final Map<String, Book> _byUsfm = {for (final b in kBooks) b.usfm: b};

/// [n] em 1..66; lança [RangeError] fora disso.
Book bookByNumber(int n) => kBooks[n - 1];

Book? bookByUsfm(String code) => _byUsfm[code.toUpperCase()];
