import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// GoRouter의 refreshListenable로 Firebase auth 상태 변화를 전달하는 싱글턴.
class AuthStateNotifier extends ChangeNotifier {
  AuthStateNotifier._() {
    _sub = FirebaseAuth.instance
        .authStateChanges()
        .listen((_) => notifyListeners());
  }

  static final AuthStateNotifier instance = AuthStateNotifier._();

  StreamSubscription<User?>? _sub;

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
