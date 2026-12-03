import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/clock.dart';

part 'prayer_database.g.dart';

// Diário de oração (extra do Apoiador). Arquivo próprio, `oracao.sqlite`,
// fora do Backup automático na nuvem (ver res/xml): os pedidos nunca vão
// para a nuvem (LGPD) e a sincronização do Plano 5 nunca lê este banco.
// Mesmo formato das outras tabelas (id UUID, datas em ms UTC, exclusão
// lógica).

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

/// Pedido do diário de oração.
typedef PrayerRow = PrayerRequest;

@DriftDatabase(tables: [PrayerRequests])
class PrayerDatabase extends _$PrayerDatabase {
  PrayerDatabase(super.executor);

  /// Para testes: fecha os streams na hora (ver UserDatabase.forTesting).
  PrayerDatabase.forTesting(QueryExecutor executor)
    : super(DatabaseConnection(executor, closeStreamsSynchronously: true));

  factory PrayerDatabase.open(File file) =>
      PrayerDatabase(NativeDatabase.createInBackground(file));

  // Mudou o esquema? Subir schemaVersion, rodar
  // `dart run drift_dev make-migrations` e escrever o passo.
  @override
  int get schemaVersion => 1;
}

/// Pedidos do diário: criar, editar, marcar respondido, apagar.
class PrayerRepository {
  PrayerRepository(this._db, this._clock);
  final PrayerDatabase _db;
  final Clock _clock;
  static const _uuid = Uuid();

  int get _now => _clock.now().toUtc().millisecondsSinceEpoch;

  /// Cria um pedido e devolve o id.
  Future<String> addPrayer(String title, String body) async {
    final id = _uuid.v4();
    final now = _now;
    await _db
        .into(_db.prayerRequests)
        .insert(
          PrayerRequestsCompanion.insert(
            id: id,
            title: title,
            body: body,
            createdAt: now,
            updatedAt: now,
          ),
        );
    return id;
  }

  Future<void> _write(String id, PrayerRequestsCompanion c) =>
      (_db.update(_db.prayerRequests)
            ..where((p) => p.id.equals(id) & p.deletedAt.isNull()))
          .write(c.copyWith(updatedAt: Value(_now)));

  /// Muda o título e/ou o texto do pedido.
  Future<void> updatePrayer(String id, {String? title, String? body}) => _write(
    id,
    PrayerRequestsCompanion(
      title: title == null ? const Value.absent() : Value(title),
      body: body == null ? const Value.absent() : Value(body),
    ),
  );

  /// "Deus respondeu": guarda a data e a nota (opcional).
  Future<void> markAnswered(String id, String? note) => _write(
    id,
    PrayerRequestsCompanion(answeredAt: Value(_now), answerNote: Value(note)),
  );

  /// Volta o pedido para "Orando".
  Future<void> unmarkAnswered(String id) => _write(
    id,
    const PrayerRequestsCompanion(
      answeredAt: Value(null),
      answerNote: Value(null),
    ),
  );

  /// Apaga (exclusão lógica: grava deleted_at).
  Future<void> deletePrayer(String id) =>
      _write(id, PrayerRequestsCompanion(deletedAt: Value(_now)));

  /// Pedidos não apagados, o mais recente primeiro.
  Stream<List<PrayerRow>> watchPrayers() =>
      (_db.select(_db.prayerRequests)
            ..where((p) => p.deletedAt.isNull())
            ..orderBy([
              (p) => OrderingTerm.desc(p.createdAt),
              (p) => OrderingTerm.desc(p.id),
            ]))
          .watch();
}

/// Abre `oracao.sqlite` na pasta de suporte do app.
final prayerDatabaseProvider = FutureProvider<PrayerDatabase>((ref) async {
  final dir = await getApplicationSupportDirectory();
  final db = PrayerDatabase.open(File('${dir.path}/oracao.sqlite'));
  ref.onDispose(db.close);
  return db;
});

final prayerRepositoryProvider = FutureProvider<PrayerRepository>(
  (ref) async => PrayerRepository(
    await ref.watch(prayerDatabaseProvider.future),
    ref.watch(clockProvider),
  ),
);
