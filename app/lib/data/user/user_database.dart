import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import 'user_database.steps.dart';

part 'user_database.g.dart';

// Dados do usuário (local-first). Toda linha tem id UUID, datas em ms UTC,
// exclusão lógica (deleted_at) e o app de origem — pronto para sincronizar
// com a nuvem no Plano 5. Fica fora das regras de exclusão do backup: o
// Backup automático do Android leva este arquivo para o celular novo.

@TableIndex(name: 'highlights_chapter', columns: {#book, #chapter})
@TableIndex(
  name: 'highlights_verse_unique',
  columns: {#book, #chapter, #verse},
  unique: true,
)
class Highlights extends Table {
  TextColumn get id => text()();
  IntColumn get book => integer()();
  IntColumn get chapter => integer()();
  IntColumn get verse => integer()();
  IntColumn get color => integer()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()();
  TextColumn get app => text().withDefault(const Constant('biblia'))();

  @override
  Set<Column> get primaryKey => {id};
}

@TableIndex(name: 'notes_chapter', columns: {#book, #chapter})
@TableIndex(
  name: 'notes_verse_unique',
  columns: {#book, #chapter, #verse},
  unique: true,
)
class Notes extends Table {
  TextColumn get id => text()();
  IntColumn get book => integer()();
  IntColumn get chapter => integer()();
  IntColumn get verse => integer()();
  TextColumn get body => text()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()();
  TextColumn get app => text().withDefault(const Constant('biblia'))();

  @override
  Set<Column> get primaryKey => {id};
}

@TableIndex(name: 'favorites_chapter', columns: {#book, #chapter})
@TableIndex(
  name: 'favorites_verse_unique',
  columns: {#book, #chapter, #verse},
  unique: true,
)
class Favorites extends Table {
  TextColumn get id => text()();
  IntColumn get book => integer()();
  IntColumn get chapter => integer()();
  IntColumn get verse => integer()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()();
  TextColumn get app => text().withDefault(const Constant('biblia'))();

  @override
  Set<Column> get primaryKey => {id};
}

@TableIndex(
  name: 'chapter_reads_chapter',
  columns: {#book, #chapter},
  unique: true,
)
class ChapterReads extends Table {
  TextColumn get id => text()();
  IntColumn get book => integer()();
  IntColumn get chapter => integer()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()();
  TextColumn get app => text().withDefault(const Constant('biblia'))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Histórico por dia (data local 'AAAA-MM-DD'); permite recalcular a sequência.
class ActivityDays extends Table {
  TextColumn get day => text()();

  /// Tipos de atividade do dia, separados por vírgula (ex.: "chapter,devotional").
  TextColumn get kinds => text()();
  IntColumn get updatedAt => integer()();
  TextColumn get app => text().withDefault(const Constant('biblia'))();

  @override
  Set<Column> get primaryKey => {day};
}

class Achievements extends Table {
  TextColumn get code => text()();
  IntColumn get unlockedAt => integer()();
  TextColumn get app => text().withDefault(const Constant('biblia'))();

  @override
  Set<Column> get primaryKey => {code};
}

/// Devocional lido numa data local ('AAAA-MM-DD'): uma linha por data.
@TableIndex(name: 'devotional_reads_day', columns: {#dayKey}, unique: true)
class DevotionalReads extends Table {
  TextColumn get id => text()();
  TextColumn get dayKey => text()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()();
  TextColumn get app => text().withDefault(const Constant('biblia'))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Inscrição num plano de leitura. Sair do plano grava deleted_at; começar
/// de novo cria outra inscrição (a antiga fica no histórico).
@TableIndex(name: 'plan_enrollments_plan', columns: {#planId})
class PlanEnrollments extends Table {
  TextColumn get id => text()();
  TextColumn get planId => text()();
  TextColumn get startDay => text()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()();
  TextColumn get app => text().withDefault(const Constant('biblia'))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Dia de plano concluído: uma linha por (inscrição, dia).
@TableIndex(
  name: 'plan_day_completions_day',
  columns: {#enrollmentId, #day},
  unique: true,
)
class PlanDayCompletions extends Table {
  TextColumn get id => text()();
  TextColumn get enrollmentId => text()();
  IntColumn get day => integer()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()();
  TextColumn get app => text().withDefault(const Constant('biblia'))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Pedido do diário de oração (extra do Apoiador). Só no aparelho: nunca
/// vai para a nuvem (ver [kLocalOnlyTables]).
@TableIndex(name: 'prayer_requests_created', columns: {#createdAt})
class PrayerRequests extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get body => text()();
  IntColumn get answeredAt => integer().nullable()();
  TextColumn get answerNote => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()();
  TextColumn get app => text().withDefault(const Constant('biblia'))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Tabelas que ficam só no aparelho: a sincronização do Plano 5 nunca as
/// envia (o diário de oração é pessoal — LGPD).
const kLocalOnlyTables = {'prayer_requests'};

@DriftDatabase(
  tables: [
    Highlights,
    Notes,
    Favorites,
    ChapterReads,
    ActivityDays,
    Achievements,
    DevotionalReads,
    PlanEnrollments,
    PlanDayCompletions,
    PrayerRequests,
  ],
)
class UserDatabase extends _$UserDatabase {
  UserDatabase(super.executor);

  /// Para testes: fecha os streams na hora em que o último ouvinte sai, sem o
  /// timer de uma volta do event loop que o drift usa por padrão (que os
  /// testes de widget acusam como "Timer still pending").
  UserDatabase.forTesting(QueryExecutor executor)
    : super(DatabaseConnection(executor, closeStreamsSynchronously: true));

  /// Abre (ou cria) o arquivo num isolate separado.
  factory UserDatabase.open(File file) =>
      UserDatabase(NativeDatabase.createInBackground(file));

  @override
  int get schemaVersion => 4;

  // Cada mudança de esquema: subir schemaVersion, rodar
  // `dart run drift_dev make-migrations` e escrever o passo abaixo. O teste
  // gerado em test/drift/ confere que nenhum dado se perde.
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: stepByStep(
      from1To2: (m, schema) async {
        // Uma linha por versículo/capítulo: antes de criar os índices únicos,
        // junta duplicatas (deixadas por toques rápidos) na mais recente.
        for (final (table, key) in [
          ('highlights', 'book, chapter, verse'),
          ('notes', 'book, chapter, verse'),
          ('favorites', 'book, chapter, verse'),
          ('chapter_reads', 'book, chapter'),
        ]) {
          await customStatement(
            'DELETE FROM $table WHERE id NOT IN ('
            'SELECT id FROM ('
            'SELECT id, ROW_NUMBER() OVER (PARTITION BY $key '
            'ORDER BY updated_at DESC, id) AS n FROM $table'
            ') WHERE n = 1)',
          );
        }
        await m.drop(schema.chapterReadsChapter);
        await m.create(schema.chapterReadsChapter);
        await m.create(schema.highlightsVerseUnique);
        await m.create(schema.notesVerseUnique);
        await m.create(schema.favoritesVerseUnique);
        await m.addColumn(schema.activityDays, schema.activityDays.app);
        await m.addColumn(schema.achievements, schema.achievements.app);
      },
      from2To3: (m, schema) async {
        // Plano 3: devocional lido e planos de leitura (só tabelas novas).
        await m.createTable(schema.devotionalReads);
        await m.createTable(schema.planEnrollments);
        await m.createTable(schema.planDayCompletions);
        await m.create(schema.devotionalReadsDay);
        await m.create(schema.planEnrollmentsPlan);
        await m.create(schema.planDayCompletionsDay);
      },
      from3To4: (m, schema) async {
        // Plano 6: diário de oração (só tabela nova).
        await m.createTable(schema.prayerRequests);
        await m.create(schema.prayerRequestsCreated);
      },
    ),
  );
}
