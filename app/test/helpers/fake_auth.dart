import 'dart:async';

import 'package:sarca/features/account/auth_port.dart';

/// Login falso: entra na hora com [nextGoogle]; null simula a pessoa
/// desistindo na escolha da conta.
class FakeAuth implements AuthPort {
  FakeAuth({this.signedIn});

  final _changes = StreamController<CloudUser?>.broadcast();
  CloudUser? signedIn;
  CloudUser? nextGoogle = (id: 'u1', email: 'ana@gmail.com', name: 'Ana');
  bool offline = false;
  int signOuts = 0;

  @override
  Stream<CloudUser?> get changes => _changes.stream;

  @override
  CloudUser? get current => signedIn;

  @override
  Future<CloudUser?> signInWithGoogle() async {
    if (offline) throw const AuthOffline();
    signedIn = nextGoogle;
    _changes.add(signedIn);
    return signedIn;
  }

  @override
  Future<void> signOut() async {
    signOuts++;
    signedIn = null;
    _changes.add(null);
  }
}
