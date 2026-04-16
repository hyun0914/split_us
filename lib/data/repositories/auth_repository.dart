import 'package:firebase_auth/firebase_auth.dart';

const _kAnonymousSessionHours = 24;

class AuthRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<void> signInWithGoogle() async {
    final provider = GoogleAuthProvider();
    await _auth.signInWithPopup(provider);
  }

  /// 개발/테스트용 익명 로그인
  /// - 유효한 익명 세션(24시간 이내)이 이미 있으면 재사용
  /// - 만료된 경우 기존 세션 삭제 후 새로 생성
  Future<void> signInAnonymously() async {
    final current = _auth.currentUser;
    if (current != null && current.isAnonymous) {
      if (!_isAnonymousSessionExpired(current)) {
        return; // 유효한 세션 재사용
      }
      // 만료 → 기존 익명 계정 삭제 후 신규 생성
      await current.delete();
    }
    await _auth.signInAnonymously();
  }

  /// 앱 시작 시 만료된 익명 세션 자동 정리 (main.dart에서 호출)
  Future<void> expireAnonymousSessionIfNeeded() async {
    final user = _auth.currentUser;
    if (user == null || !user.isAnonymous) return;
    if (_isAnonymousSessionExpired(user)) {
      await user.delete();
    }
  }

  /// 현재 익명 세션의 남은 시간 (null이면 익명 세션 없음)
  Duration? get anonymousSessionRemaining {
    final user = _auth.currentUser;
    if (user == null || !user.isAnonymous) return null;
    final createdAt = user.metadata.creationTime;
    if (createdAt == null) return null;
    final elapsed = DateTime.now().difference(createdAt);
    final remaining =
        Duration(hours: _kAnonymousSessionHours) - elapsed;
    return remaining.isNegative ? Duration.zero : remaining;
  }

  Future<void> signOut() async => _auth.signOut();

  bool _isAnonymousSessionExpired(User user) {
    final createdAt = user.metadata.creationTime;
    if (createdAt == null) return true;
    return DateTime.now().difference(createdAt).inHours >=
        _kAnonymousSessionHours;
  }
}
