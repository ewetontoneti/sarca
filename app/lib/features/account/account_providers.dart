import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/clock.dart';
import '../../data/user/user_data_repository.dart';
import '../settings/reader_settings.dart';
import 'auth_port.dart';
import 'cloud_port.dart';
import 'consent.dart';
import 'supabase_cloud.dart';
import 'sync_engine.dart';

final authProvider = Provider<AuthPort>(
  (ref) => SupabaseAuth(Supabase.instance.client),
);

final cloudProvider = Provider<CloudPort>(
  (ref) => SupabaseCloud(Supabase.instance.client),
);

/// Quem está logado (null = ninguém).
final cloudUserProvider = StreamProvider<CloudUser?>((ref) async* {
  final auth = ref.watch(authProvider);
  yield auth.current;
  yield* auth.changes;
});

/// A conta de revisão da Play está logada (abre os extras do Apoiador).
/// Sem conta (ou sem servidor), falso.
final reviewAccessProvider = Provider<bool>((ref) {
  final user = ref.watch(cloudUserProvider).value;
  if (user == null) return false;
  return ref.read(authProvider).isReviewer;
});

enum SyncState { idle, syncing, ok, error }

@immutable
class SyncStatus {
  const SyncStatus(this.state, [this.at]);
  final SyncState state;

  /// Hora da última sincronização que deu certo.
  final DateTime? at;
}

/// Sincroniza, sai e exclui a conta. Nunca roda duas sincronizações ao mesmo
/// tempo: um pedido durante uma rodada vira uma rodada logo depois.
class SyncController extends Notifier<SyncStatus> {
  bool _running = false;
  bool _again = false;

  @override
  SyncStatus build() => const SyncStatus(SyncState.idle);

  Future<SyncEngine> _engine() async => SyncEngine(
    await ref.read(userDatabaseProvider.future),
    ref.read(cloudProvider),
    ref.read(sharedPreferencesProvider),
    ref.read(clockProvider),
    userId: ref.read(authProvider).current?.id,
  );

  Future<void> sync() async {
    // Pode ser chamada enquanto a tela é montada (ao abrir o app): o estado
    // só muda depois.
    await Future<void>.value();
    if (ref.read(authProvider).current == null) return;
    // LGPD: nada sobe sem o consentimento da versão atual do texto.
    if (!hasConsent(ref.read(sharedPreferencesProvider))) return;
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    final last = state.at;
    state = SyncStatus(SyncState.syncing, last);
    try {
      do {
        _again = false;
        await (await _engine()).run();
      } while (_again);
      state = SyncStatus(SyncState.ok, ref.read(clockProvider).now());
    } catch (e) {
      debugPrint('Sincronização: $e');
      state = SyncStatus(SyncState.error, last);
    } finally {
      _running = false;
    }
  }

  /// Depois de entrar: grava o consentimento e sincroniza.
  Future<void> signedIn() async {
    await recordConsent(
      ref.read(sharedPreferencesProvider),
      ref.read(clockProvider),
    );
    await sync();
  }

  /// Sai sem apagar nada do aparelho.
  Future<void> signOut() async {
    await ref.read(authProvider).signOut();
    await (await _engine()).reset();
    state = const SyncStatus(SyncState.idle);
  }

  /// Apaga a conta e tudo dela na nuvem. False se não conseguiu (sem
  /// internet); nesse caso nada muda.
  Future<bool> deleteAccount() async {
    final cloud = ref.read(cloudProvider);
    try {
      await cloud.deleteAccount();
    } on CloudOffline {
      // A resposta pode ter se perdido depois de a conta ser apagada:
      // confere no servidor antes de dizer que não deu.
      try {
        if (await cloud.accountStillExists()) return false;
      } on CloudOffline {
        return false;
      }
    }
    await signOut();
    return true;
  }
}

final syncProvider = NotifierProvider<SyncController, SyncStatus>(
  SyncController.new,
);
