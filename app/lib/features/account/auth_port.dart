import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/cloud_config.dart';

typedef CloudUser = ({String id, String email, String? name});

/// Sem internet (ou o servidor não respondeu) ao tentar entrar.
class AuthOffline implements Exception {
  const AuthOffline([this.cause]);
  final Object? cause;
}

/// Conta de revisão da Google Play. Entra pela tela de e-mail com a senha
/// no lugar do código (o revisor não recebe e-mail). Os extras só abrem se o
/// servidor marcou a conta (`app_metadata.sarca_review`), o que ninguém
/// consegue fazer pelo app.
const reviewEmail = 'revisao.play@tonetisistemas.com.br';

/// Entrar e sair da conta. Nos testes, FakeAuth.
abstract class AuthPort {
  Stream<CloudUser?> get changes;
  CloudUser? get current;

  /// Se a conta atual é a de revisão da Play, marcada pelo servidor.
  bool get isReviewer;

  /// Devolve null se a pessoa desistir na escolha da conta.
  Future<CloudUser?> signInWithGoogle();

  /// Só no iPhone. Null se a pessoa desistir.
  Future<CloudUser?> signInWithApple();

  /// Manda o código de 6 dígitos para [email] (cria a conta se não existir).
  Future<void> sendEmailCode(String email);

  /// Null se o código estiver errado ou vencido.
  Future<CloudUser?> verifyEmailCode(String email, String code);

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
  Future<CloudUser?> signInWithApple() async {
    // A Apple recebe o resumo (SHA-256) do número; o Supabase, o original.
    final rnd = Random.secure();
    final rawNonce = base64Url.encode(
      List<int>.generate(32, (_) => rnd.nextInt(256)),
    );
    final AuthorizationCredentialAppleID credential;
    try {
      credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: sha256.convert(utf8.encode(rawNonce)).toString(),
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) return null;
      throw AuthOffline(e);
    }
    final idToken = credential.identityToken;
    if (idToken == null) throw const AuthOffline('sem identityToken');
    try {
      final res = await _client.auth.signInWithIdToken(
        provider: OAuthProvider.apple,
        idToken: idToken,
        nonce: rawNonce,
      );
      // A Apple só manda o nome na primeira vez.
      final name = [
        credential.givenName,
        credential.familyName,
      ].whereType<String>().join(' ').trim();
      if (name.isNotEmpty) {
        try {
          await _client.auth.updateUser(UserAttributes(data: {'name': name}));
        } catch (_) {
          // O nome é só enfeite; entrar já deu certo.
        }
      }
      return _toCloudUser(_client.auth.currentUser ?? res.user);
    } catch (e) {
      throw AuthOffline(e);
    }
  }

  @override
  bool get isReviewer =>
      _client.auth.currentUser?.appMetadata['sarca_review'] == true;

  @override
  Future<void> sendEmailCode(String email) async {
    // A conta de revisão entra com senha: não manda código.
    if (email.trim().toLowerCase() == reviewEmail) return;
    try {
      await _client.auth.signInWithOtp(email: email, shouldCreateUser: true);
    } catch (e) {
      throw AuthOffline(e);
    }
  }

  @override
  Future<CloudUser?> verifyEmailCode(String email, String code) async {
    try {
      final res = email.trim().toLowerCase() == reviewEmail
          ? await _client.auth.signInWithPassword(
              email: reviewEmail,
              password: code,
            )
          : await _client.auth.verifyOTP(
              type: OtpType.email,
              email: email,
              token: code,
            );
      return _toCloudUser(res.user);
    } on AuthException catch (e) {
      // 4xx = código errado/vencido; o resto é falha de rede ou do servidor.
      final status = int.tryParse(e.statusCode ?? '');
      if (status != null && status >= 400 && status < 500) return null;
      throw AuthOffline(e);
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
