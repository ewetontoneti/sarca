/// Um registro na nuvem do Sarça (tabela public.user_records): uma linha do
/// aparelho, identificada pelo tipo e pela chave natural.
class CloudRecord {
  const CloudRecord({
    required this.kind,
    required this.key,
    required this.data,
    required this.updatedAt,
    this.deletedAt,
    this.serverAt,
  });

  final String kind;
  final String key;

  /// A linha inteira (inclusive o id local, para manter o mesmo id entre
  /// aparelhos).
  final Map<String, Object?> data;

  /// Hora da última mudança, em ms, pelo relógio do aparelho que mudou.
  final int updatedAt;
  final int? deletedAt;

  /// Carimbo do servidor; só existe no que veio da nuvem.
  final DateTime? serverAt;

  CloudRecord withServerAt(DateTime at) => CloudRecord(
    kind: kind,
    key: key,
    data: data,
    updatedAt: updatedAt,
    deletedAt: deletedAt,
    serverAt: at,
  );

  /// Formato do push_records.
  Map<String, Object?> toPush(String app) => {
    'app': app,
    'kind': kind,
    'key': key,
    'data': data,
    'updated_at': updatedAt,
    'deleted_at': deletedAt,
  };

  /// Linha devolvida pelo pull_records.
  factory CloudRecord.fromRow(Map<String, dynamic> row) => CloudRecord(
    kind: row['kind'] as String,
    key: row['key'] as String,
    data: Map<String, Object?>.from(row['data'] as Map),
    updatedAt: (row['updated_at'] as num).toInt(),
    deletedAt: (row['deleted_at'] as num?)?.toInt(),
    serverAt: DateTime.parse(row['server_at'] as String).toUtc(),
  );
}

/// Sem internet, ou o servidor não respondeu.
class CloudOffline implements Exception {
  const CloudOffline([this.cause]);
  final Object? cause;
  @override
  String toString() => 'CloudOffline($cause)';
}

/// A nuvem, vista pelo app. Nos testes, FakeCloud.
/// Onde a busca parou: carimbo do servidor e, para desempatar registros com
/// o mesmo carimbo, o tipo e a chave.
typedef PullCursor = ({DateTime at, String kind, String key});

PullCursor cursorOf(CloudRecord r) =>
    (at: r.serverAt!, kind: r.kind, key: r.key);

int compareCursor(PullCursor a, PullCursor b) {
  final t = a.at.compareTo(b.at);
  if (t != 0) return t;
  final k = a.kind.compareTo(b.kind);
  return k != 0 ? k : a.key.compareTo(b.key);
}

abstract class CloudPort {
  /// Envia; na nuvem, só troca o que tiver updated_at maior.
  Future<void> push(List<CloudRecord> records);

  /// Uma página (até 1000) do que mudou na nuvem depois de [after], em
  /// ordem de (server_at, kind, key). Vazia quando não há mais nada.
  Future<List<CloudRecord>> pull(PullCursor after);

  /// Apaga a conta e tudo o que ela tem na nuvem.
  Future<void> deleteAccount();

  /// A conta ainda existe no servidor? Serve para conferir uma exclusão
  /// cuja resposta se perdeu. Sem internet: [CloudOffline].
  Future<bool> accountStillExists();
}
