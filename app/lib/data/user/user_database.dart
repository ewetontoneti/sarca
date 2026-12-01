import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

part 'user_database.g.dart';

// Dados do usuário (local-first). Toda linha tem id UUID, datas em ms UTC,
// exclusão lógica (deleted_at) e o app de origem — pronto para sincronizar
// com a nuvem no Plano 5. Fica fora das regras de exclusão do backup: o
// Backup automático do Android leva este arquivo para o celular novo.

@TableIndex(name: 'highlights_chapter', columns: {#book, #chapter})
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

@TableIndex(name: 'chapter_reads_chapter', columns: {#book, #chapter})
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

  @override
  Set<Column> get primaryKey => {day};
}

class Achievements extends Table {
  TextColumn get code => text()();
  IntColumn get unlockedAt => integer()();

  @override
  Set<Column> get primaryKey => {code};
}

@DriftDatabase(
  tables: [
    Highlights,
    Notes,
    Favorites,
    ChapterReads,
    ActivityDays,
    Achievements,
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
  int get schemaVersion => 1;
}
