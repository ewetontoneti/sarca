/// Nota curta de contexto de um versículo muito lido (extra do Apoiador).
class ContextNote {
  const ContextNote({required this.ref, required this.text});

  /// Ex.: "Jo 3:16".
  final String ref;
  final String text;

  /// Todas as notas do arquivo `{"Jo 3:16": "…"}`.
  static List<ContextNote> allFromJson(Map<String, Object?> j) => [
    for (final e in j.entries)
      ContextNote(ref: e.key, text: e.value! as String),
  ];
}
