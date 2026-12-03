import 'package:drift/drift.dart';

import '../../data/user/user_database.dart';
import 'cloud_port.dart';

/// Tudo o que pode subir para a nuvem. Lista fechada: uma tabela nova só sobe
/// se for incluída aqui de propósito. O diário de oração nunca entra (ele nem
/// está neste banco). Igual ao check da tabela public.user_records.
const kSyncedKinds = {
  'highlight',
  'note',
  'favorite',
  'chapter_read',
  'activity_day',
  'achievement',
  'devotional_read',
  'plan_enrollment',
  'plan_day',
  'consent',
};

/// Monta um registro, recusando tipo fora da lista.
CloudRecord recordFor(
  String kind,
  String key,
  Map<String, Object?> data,
  int updatedAt, {
  int? deletedAt,
}) {
  if (!kSyncedKinds.contains(kind)) {
    throw ArgumentError.value(kind, 'kind', 'não sobe para a nuvem');
  }
  return CloudRecord(
    kind: kind,
    key: key,
    data: data,
    updatedAt: updatedAt,
    deletedAt: deletedAt,
  );
}

/// Um tipo sincronizado: a tabela local, a chave natural e a conversão.
class SyncKind {
  const SyncKind({
    required this.kind,
    required this.table,
    required this.keyOf,
    required this.decode,
    this.updatedAtField = 'updatedAt',
  });

  final String kind;
  final TableInfo<Table, DataClass> table;

  /// Chave natural a partir da linha (em JSON do drift).
  final String Function(Map<String, Object?> json) keyOf;

  /// Linha do drift a partir do JSON guardado na nuvem.
  final Insertable<DataClass> Function(Map<String, Object?> json) decode;

  final String updatedAtField;

  int updatedAtOf(Map<String, Object?> json) =>
      (json[updatedAtField] as num).toInt();

  CloudRecord encode(Map<String, Object?> json) => recordFor(
    kind,
    keyOf(json),
    json,
    updatedAtOf(json),
    deletedAt: (json['deletedAt'] as num?)?.toInt(),
  );
}

String _verse(Map<String, Object?> j) =>
    '${j['book']}:${j['chapter']}:${j['verse']}';

List<SyncKind> syncKinds(UserDatabase db) => [
  SyncKind(
    kind: 'highlight',
    table: db.highlights,
    keyOf: _verse,
    decode: (j) => Highlight.fromJson(j),
  ),
  SyncKind(
    kind: 'note',
    table: db.notes,
    keyOf: _verse,
    decode: (j) => Note.fromJson(j),
  ),
  SyncKind(
    kind: 'favorite',
    table: db.favorites,
    keyOf: _verse,
    decode: (j) => Favorite.fromJson(j),
  ),
  SyncKind(
    kind: 'chapter_read',
    table: db.chapterReads,
    keyOf: (j) => '${j['book']}:${j['chapter']}',
    decode: (j) => ChapterRead.fromJson(j),
  ),
  SyncKind(
    kind: 'activity_day',
    table: db.activityDays,
    keyOf: (j) => j['day'] as String,
    decode: (j) => ActivityDay.fromJson(j),
  ),
  SyncKind(
    kind: 'achievement',
    table: db.achievements,
    keyOf: (j) => j['code'] as String,
    decode: (j) => Achievement.fromJson(j),
    updatedAtField: 'unlockedAt',
  ),
  SyncKind(
    kind: 'devotional_read',
    table: db.devotionalReads,
    keyOf: (j) => j['dayKey'] as String,
    decode: (j) => DevotionalRead.fromJson(j),
  ),
  SyncKind(
    kind: 'plan_enrollment',
    table: db.planEnrollments,
    keyOf: (j) => j['id'] as String,
    decode: (j) => PlanEnrollment.fromJson(j),
  ),
  SyncKind(
    kind: 'plan_day',
    table: db.planDayCompletions,
    keyOf: (j) => '${j['enrollmentId']}:${j['day']}',
    decode: (j) => PlanDayCompletion.fromJson(j),
  ),
];
