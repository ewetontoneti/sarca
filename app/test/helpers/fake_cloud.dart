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

  int pushCalls = 0;
  int deleteCalls = 0;

  static String id(String kind, String key) => '$kind|$key';

  DateTime _nextServerAt() =>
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
    for (var i = 0; i < list.length; i++) {
      if (failPushAfter != null && i >= failPushAfter!) {
        failPushAfter = null;
        throw const CloudOffline();
      }
      put(list[i]);
    }
  }

  @override
  Future<List<CloudRecord>> pull(DateTime since) async {
    if (offline) throw const CloudOffline();
    final out = records.values.where((r) => r.serverAt!.isAfter(since)).toList()
      ..sort((a, b) => a.serverAt!.compareTo(b.serverAt!));
    return out.take(pageSize).toList();
  }

  @override
  Future<void> deleteAccount() async {
    deleteCalls++;
    if (offline) throw const CloudOffline();
    records.clear();
  }
}
