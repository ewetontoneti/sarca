/// Inscrições em planos por tema ficam na mesma tabela dos planos básicos,
/// com o id `tema:<id do plano>`.
const kTopicalPrefix = 'tema:';

String topicalEnrollmentId(String planId) => '$kTopicalPrefix$planId';

/// Id do plano por tema, ou null se a inscrição é de um plano básico.
String? topicalPlanIdOf(String enrollmentPlanId) =>
    enrollmentPlanId.startsWith(kTopicalPrefix)
    ? enrollmentPlanId.substring(kTopicalPrefix.length)
    : null;
