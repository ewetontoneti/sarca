import 'dart:async';

import 'package:sarca/features/account/auth_port.dart';

/// Login falso: entra na hora com [nextGoogle] / [nextApple]; null simula a
/// pessoa desistindo. O código de e-mail certo é [kFakeCode].
class FakeAuth implements AuthPort {
  /// Último código (ou senha) digitado na tela do e-mail.
  String? lastCode;
  FakeAuth({this.signedIn});

  static const kFakeCode = '123456';

  final _changes = StreamController<CloudUser?>.broadcast();
  CloudUser? signedIn;
  CloudUser? nextGoogle = (id: 'u1', email: 'ana@gmail.com', name: 'Ana');
  CloudUser? nextApple = (id: 'u2', email: 'ana@icloud.com', name: 'Ana');
  bool offline = false;

  /// Conta de revisão da Play (extras liberados pelo servidor).
  bool reviewer = false;

  /// Erro inesperado (nem internet, nem desistência) ao entrar.
  Object? unexpected;
  int signOuts = 0;
  final codesSent = <String>[];

  @override
  Stream<CloudUser?> get changes => _changes.stream;

  @override
  CloudUser? get current => signedIn;

  @override
  bool get isReviewer => signedIn != null && reviewer;

  void _enter(CloudUser? u) {
    signedIn = u;
    _changes.add(u);
  }

  @override
  Future<CloudUser?> signInWithGoogle() async {
    if (offline) throw const AuthOffline();
    if (unexpected != null) throw unexpected!;
    _enter(nextGoogle);
    return signedIn;
  }

  @override
  Future<CloudUser?> signInWithApple() async {
    if (offline) throw const AuthOffline();
    _enter(nextApple);
    return signedIn;
  }

  @override
  Future<void> sendEmailCode(String email) async {
    if (offline) throw const AuthOffline();
    if (unexpected != null) throw unexpected!;
    codesSent.add(email);
  }

  @override
  Future<CloudUser?> verifyEmailCode(String email, String code) async {
    if (offline) throw const AuthOffline();
    lastCode = code;
    if (code != kFakeCode) return null;
    _enter((id: 'u3', email: email, name: null));
    return signedIn;
  }

  @override
  Future<void> signOut() async {
    signOuts++;
    _enter(null);
  }
}
