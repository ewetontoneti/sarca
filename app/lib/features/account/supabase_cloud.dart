import 'package:supabase_flutter/supabase_flutter.dart';

import 'cloud_port.dart';

/// A nuvem de verdade: funções push_records / pull_records e a função
/// delete-account no Supabase. Qualquer falha vira [CloudOffline]; quem
/// chama tenta de novo depois.
class SupabaseCloud implements CloudPort {
  SupabaseCloud(this._client, {this.app = 'biblia'});

  final SupabaseClient _client;
  final String app;

  static const _batch = 200;

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on CloudOffline {
      rethrow;
    } catch (e) {
      throw CloudOffline(e);
    }
  }

  @override
  Future<void> push(List<CloudRecord> records) => _guard(() async {
    for (var i = 0; i < records.length; i += _batch) {
      final part = records.skip(i).take(_batch);
      await _client.rpc<dynamic>(
        'push_records',
        params: {
          'records': [for (final r in part) r.toPush(app)],
        },
      );
    }
  });

  @override
  Future<List<CloudRecord>> pull(PullCursor after) => _guard(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'pull_records',
      params: {
        'p_app': app,
        'p_since': after.at.toUtc().toIso8601String(),
        'p_kind': after.kind,
        'p_key': after.key,
      },
    );
    return [
      for (final row in rows)
        CloudRecord.fromRow(Map<String, dynamic>.from(row as Map)),
    ];
  });

  @override
  Future<void> deleteAccount() => _guard(() async {
    final res = await _client.functions.invoke(
      'delete-account',
      method: HttpMethod.post,
    );
    if (res.status != 200) throw CloudOffline('delete-account ${res.status}');
  });

  @override
  Future<bool> accountStillExists() async {
    try {
      final res = await _client.auth.getUser();
      return res.user != null;
    } on AuthException catch (e) {
      // 4xx: o servidor não acha mais o usuário (conta já excluída).
      final code = int.tryParse(e.statusCode ?? '');
      if (code != null && code >= 400 && code < 500) return false;
      throw CloudOffline(e);
    } catch (e) {
      throw CloudOffline(e);
    }
  }
}
