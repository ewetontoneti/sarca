import 'package:drift/drift.dart';

/// Banco de conteúdo (somente leitura) criado por `tool/build_bible_db.dart`.
/// Não declara tabelas: o esquema vem pronto no arquivo e é lido com
/// `customSelect`. Não há migrations.
class ContentDatabase extends GeneratedDatabase {
  ContentDatabase(super.executor);

  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (_) async {},
        onUpgrade: (_, _, _) async {},
      );
}
