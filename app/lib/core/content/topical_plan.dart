/// Um dia de plano temático: de 1 a 4 passagens e uma frase opcional.
class TopicalPlanDay {
  const TopicalPlanDay({required this.refs, this.thought});

  /// Passagens, ex.: "Fp 4:4-9", "Sl 23". Nunca atravessam capítulos.
  final List<String> refs;
  final String? thought;

  factory TopicalPlanDay.fromJson(Map<String, Object?> j) => TopicalPlanDay(
    refs: (j['refs']! as List).cast<String>(),
    thought: j['thought'] as String?,
  );
}

/// Plano de leitura por tema (extra do Apoiador).
class TopicalPlan {
  const TopicalPlan({
    required this.id,
    required this.title,
    required this.intro,
    required this.days,
  });

  /// Identificador em kebab-case, ex.: 'ansiedade'.
  final String id;
  final String title;
  final String intro;
  final List<TopicalPlanDay> days;

  factory TopicalPlan.fromJson(Map<String, Object?> j) => TopicalPlan(
    id: j['id']! as String,
    title: j['title']! as String,
    intro: j['intro']! as String,
    days: [
      for (final d in j['days']! as List)
        TopicalPlanDay.fromJson((d as Map).cast<String, Object?>()),
    ],
  );
}
