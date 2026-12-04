import 'package:sarca/features/account/cloud_port.dart';

/// Nuvem em memória com as mesmas regras do Supabase (push_records /
/// pull_records): vence o maior updated_at, empate não regrava, e cada
/// gravação ganha um carimbo do servidor (server_at) crescente.
class FakeCloud implements CloudPort {
  final records = <String, CloudRecord>{};
  int _tick = 0;

  /// Tamanho da página do pull (o Supabase devolve até 1000).
  int pageSize = 1000;

  /// Grava só os N primeiros do próximo push e depois falha (queda no meio).
  int? failPushAfter;

  /// Sem internet: tudo falha.
  bool offline = false;

  /// Todos os registros de um mesmo envio ganham o mesmo carimbo (o
  /// servidor pode repetir o microssegundo numa gravação em lote).
  bool sameStampPerPush = false;
  DateTime? _pushStamp;

  /// A conta é apagada, mas a resposta se perde no caminho.
  bool deleteResponseLost = false;
  bool accountDeleted = false;

  int pushCalls = 0;
  int deleteCalls = 0;

  static String id(String kind, String key) => '$kind|$key';

  DateTime _nextServerAt() =>
      _pushStamp ??
      DateTime.utc(2026, 12, 1).add(Duration(microseconds: ++_tick));

  /// Grava direto (como se outro aparelho tivesse enviado).
  void put(CloudRecord r) {
    final old = records[id(r.kind, r.key)];
    if (old != null && r.updatedAt <= old.updatedAt) return;
    records[id(r.kind, r.key)] = r.withServerAt(_nextServerAt());
  }

  @override
  Future<void> push(List<CloudRecord> list) async {
    pushCalls++;
    if (offline) throw const CloudOffline();
    if (sameStampPerPush) {
      _pushStamp = null;
      _pushStamp = _nextServerAt();
    }
    try {
      for (var i = 0; i < list.length; i++) {
        if (failPushAfter != null && i >= failPushAfter!) {
          failPushAfter = null;
          throw const CloudOffline();
        }
        put(list[i]);
      }
    } finally {
      _pushStamp = null;
    }
  }

  @override
  Future<List<CloudRecord>> pull(PullCursor after) async {
    if (offline) throw const CloudOffline();
    final out =
        records.values
            .where((r) => compareCursor(cursorOf(r), after) > 0)
            .toList()
          ..sort((a, b) => compareCursor(cursorOf(a), cursorOf(b)));
    return out.take(pageSize).toList();
  }

  @override
  Future<void> deleteAccount() async {
    deleteCalls++;
    if (offline) throw const CloudOffline();
    records.clear();
    accountDeleted = true;
    if (deleteResponseLost) throw const CloudOffline('resposta perdida');
  }

  @override
  Future<bool> accountStillExists() async {
    if (offline) throw const CloudOffline();
    return !accountDeleted;
  }
}
