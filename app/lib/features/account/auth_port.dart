import 'dart:async';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/cloud_config.dart';

typedef CloudUser = ({String id, String email, String? name});

/// Sem internet (ou o servidor não respondeu) ao tentar entrar.
class AuthOffline implements Exception {
  const AuthOffline([this.cause]);
  final Object? cause;
}

/// Entrar e sair da conta. Nos testes, FakeAuth.
abstract class AuthPort {
  Stream<CloudUser?> get changes;
  CloudUser? get current;

  /// Devolve null se a pessoa desistir na escolha da conta.
  Future<CloudUser?> signInWithGoogle();
  Future<void> signOut();
}

CloudUser? _toCloudUser(User? u) => u == null
    ? null
    : (
        id: u.id,
        email: u.email ?? '',
        name:
            u.userMetadata?['name'] as String? ??
            u.userMetadata?['full_name'] as String?,
      );

class SupabaseAuth implements AuthPort {
  SupabaseAuth(this._client);
  final SupabaseClient _client;
  bool _googleReady = false;

  @override
  Stream<CloudUser?> get changes =>
      _client.auth.onAuthStateChange.map((s) => _toCloudUser(s.session?.user));

  @override
  CloudUser? get current => _toCloudUser(_client.auth.currentUser);

  @override
  Future<CloudUser?> signInWithGoogle() async {
    final google = GoogleSignIn.instance;
    if (!_googleReady) {
      await google.initialize(serverClientId: kGoogleWebClientId);
      _googleReady = true;
    }
    final GoogleSignInAccount account;
    try {
      account = await google.authenticate();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return null;
      }
      throw AuthOffline(e);
    }
    final idToken = account.authentication.idToken;
    if (idToken == null) throw const AuthOffline('sem idToken');
    try {
      final res = await _client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
      );
      return _toCloudUser(res.user);
    } catch (e) {
      throw AuthOffline(e);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } catch (_) {
      // Sem internet: a sessão local sai mesmo assim.
    }
    if (_googleReady) unawaited(GoogleSignIn.instance.signOut());
  }
}
