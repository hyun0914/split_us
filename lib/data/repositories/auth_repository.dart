import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:split_us/core/auth/auth_state_notifier.dart';

const _kAnonymousSessionHours = 24;

class AuthRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<void> signInWithGoogle() async {
    AuthStateNotifier.instance.resumeDevSession();
    final provider = GoogleAuthProvider();
    await _auth.signInWithPopup(provider);
  }

  /// 개발/테스트용 익명 로그인
  /// - pause 상태라면 기존 익명 세션을 재개 (새 계정 생성 안 함)
  /// - 24시간 이내 유효 세션이면 재사용
  /// - 만료된 경우 기존 계정 삭제 후 신규 생성
  Future<void> signInAnonymously() async {
    AuthStateNotifier.instance.resumeDevSession();

    final current = _auth.currentUser;
    if (current != null && current.isAnonymous) {
      if (!_isExpired(current)) return; // ← 유효한 세션 재사용
      await current.delete(); // 만료 → 삭제 후 신규
    }
    await _auth.signInAnonymously();
  }

  /// 로그아웃
  /// - 익명 유저(debug): Firebase 세션 유지, 라우터만 /login으로 이동 (pause)
  /// - 일반 유저: 실제 Firebase signOut
  Future<void> signOut() async {
    final user = _auth.currentUser;
    if (kDebugMode && user?.isAnonymous == true) {
      AuthStateNotifier.instance.pauseDevSession();
      return;
    }
    await _auth.signOut();
  }

  /// 앱 시작 시 만료된 익명 세션 자동 정리
  Future<void> expireAnonymousSessionIfNeeded() async {
    final user = _auth.currentUser;
    if (user == null || !user.isAnonymous) return;
    if (_isExpired(user)) await user.delete();
  }

  /// 현재 익명 세션의 남은 시간 (null = 익명 세션 없음)
  Duration? get anonymousSessionRemaining {
    final user = _auth.currentUser;
    if (user == null || !user.isAnonymous) return null;
    final createdAt = user.metadata.creationTime;
    if (createdAt == null) return null;
    final remaining =
        Duration(hours: _kAnonymousSessionHours) - DateTime.now().difference(createdAt);
    return remaining.isNegative ? Duration.zero : remaining;
  }

  bool _isExpired(User user) {
    final createdAt = user.metadata.creationTime;
    if (createdAt == null) return true;
    return DateTime.now().difference(createdAt).inHours >= _kAnonymousSessionHours;
  }
}
