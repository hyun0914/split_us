import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// GoRouter의 refreshListenable 및 익명 세션 pause 상태를 관리하는 싱글턴.
/// Firebase auth 상태 변화와 devSessionPaused 변화를 모두 라우터에 전달한다.
class AuthStateNotifier extends ChangeNotifier {
  AuthStateNotifier._() {
    _sub = FirebaseAuth.instance
        .authStateChanges()
        .listen((_) => notifyListeners());
  }

  static final AuthStateNotifier instance = AuthStateNotifier._();

  StreamSubscription<User?>? _sub;

  /// true: 익명 유저가 "로그아웃"을 눌렀지만 Firebase 세션은 살아있는 상태
  bool _devSessionPaused = false;
  bool get devSessionPaused => _devSessionPaused;

  /// 익명 유저 "로그아웃" 시 호출 — Firebase는 유지, 라우터만 /login으로
  void pauseDevSession() {
    _devSessionPaused = true;
    notifyListeners();
  }

  /// 개발자 버튼 재진입 시 호출 — 일시 중지 해제
  void resumeDevSession() {
    _devSessionPaused = false;
    // signInAnonymously가 authStateChanges를 발행하므로 별도 notifyListeners 불필요
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
