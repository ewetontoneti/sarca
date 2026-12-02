/// Nota de rodapé de uma leitura: citada no corpo como "[mark]".
class Footnote {
  const Footnote({required this.mark, required this.text});
  final String mark;
  final String text;

  factory Footnote.fromJson(Map<String, Object?> j) =>
      Footnote(mark: j['mark']! as String, text: j['text']! as String);
}

/// Uma leitura de "Manhã e Noite" (Spurgeon, 1865–1866), traduzida.
class SpurgeonReading {
  const SpurgeonReading({
    required this.ref,
    required this.translation,
    required this.verseText,
    required this.body,
    required this.notes,
  });

  /// Versículo do início, ex.: "Js 5:12".
  final String ref;

  /// Tradução de onde o versículo foi citado ('blivre' ou 'nbv').
  final String translation;

  /// Trecho exato do versículo que Spurgeon cita (pode ser só parte dele).
  final String verseText;

  /// Parágrafos da leitura.
  final List<String> body;
  final List<Footnote> notes;

  factory SpurgeonReading.fromJson(Map<String, Object?> j) => SpurgeonReading(
    ref: j['ref']! as String,
    translation: j['translation']! as String,
    verseText: j['verseText']! as String,
    body: (j['body']! as List).cast<String>(),
    notes: [
      for (final n in (j['notes'] as List?) ?? const [])
        Footnote.fromJson((n as Map).cast<String, Object?>()),
    ],
  );
}

/// As duas leituras de um dia ('MM-DD').
class SpurgeonDay {
  const SpurgeonDay({required this.morning, required this.evening});
  final SpurgeonReading morning;
  final SpurgeonReading evening;

  factory SpurgeonDay.fromJson(Map<String, Object?> j) => SpurgeonDay(
    morning: SpurgeonReading.fromJson(
      (j['manha']! as Map).cast<String, Object?>(),
    ),
    evening: SpurgeonReading.fromJson(
      (j['noite']! as Map).cast<String, Object?>(),
    ),
  );
}
