import 'package:firebase_auth/firebase_auth.dart';

class AuthRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  /// Google 계정으로 로그인/연결.
  /// - 게스트(익명) 상태였다면 계정을 연결(link)해서 지금까지 만든 그룹이 그대로 유지된다.
  /// - 그 Google 계정이 이미 다른 곳에서 가입되어 있으면(credential-already-in-use)
  ///   연결이 불가능하므로 해당 계정으로 일반 로그인한다 (이 기기의 게스트 데이터는 이어지지 않음).
  Future<void> signInWithGoogle() async {
    final provider = GoogleAuthProvider();
    final current = _auth.currentUser;

    if (current != null && current.isAnonymous) {
      try {
        await current.linkWithPopup(provider);
        return;
      } on FirebaseAuthException catch (e) {
        if (e.code != 'credential-already-in-use') rethrow;
      }
    }

    await _auth.signInWithPopup(provider);
  }

  /// 로그아웃 후 곧바로 새 게스트 세션으로 전환한다.
  /// (이 앱은 항상 게스트 또는 Google 로그인 상태 중 하나이며, 로그아웃 없는 상태는 없다)
  Future<void> signOut() async {
    await _auth.signOut();
    await _auth.signInAnonymously();
  }
}
