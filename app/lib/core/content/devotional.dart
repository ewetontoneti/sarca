/// Versículo-chave citado literalmente de uma tradução.
class KeyVerse {
  const KeyVerse({
    required this.ref,
    required this.translation,
    required this.text,
  });
  final String ref;

  /// 'blivre' ou 'nbv'.
  final String translation;
  final String text;

  factory KeyVerse.fromJson(Map<String, Object?> j) => KeyVerse(
    ref: j['ref']! as String,
    translation: j['translation']! as String,
    text: j['text']! as String,
  );
}

/// Devocional do dia: versículo-chave → reflexão → aplicação → oração.
class Devotional {
  const Devotional({
    required this.title,
    required this.verse,
    required this.body,
    required this.application,
    required this.prayer,
  });
  final String title;
  final KeyVerse verse;

  /// Parágrafos da reflexão.
  final List<String> body;
  final String application;
  final String prayer;

  factory Devotional.fromJson(Map<String, Object?> j) => Devotional(
    title: j['title']! as String,
    verse: KeyVerse.fromJson((j['verse']! as Map).cast<String, Object?>()),
    body: (j['body']! as List).cast<String>(),
    application: j['application']! as String,
    prayer: j['prayer']! as String,
  );
}
