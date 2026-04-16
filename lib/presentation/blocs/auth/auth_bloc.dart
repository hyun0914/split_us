import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:split_us/data/repositories/auth_repository.dart';

import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _repo;
  StreamSubscription<User?>? _sub;

  AuthBloc(this._repo) : super(AuthInitial()) {
    on<AuthGoogleSignInRequested>(_onGoogleSignIn);
    on<AuthGuestSignInRequested>(_onGuestSignIn);
    on<AuthSignOutRequested>(_onSignOut);
    on<AuthUserChanged>(_onUserChanged);

    // Firebase auth 상태 변화를 BLoC 이벤트로 전달
    _sub = _repo.authStateChanges.listen(
      (user) => add(AuthUserChanged(user)),
    );
  }

  Future<void> _onGoogleSignIn(
    AuthGoogleSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      await _repo.signInWithGoogle();
      // 성공 시 AuthUserChanged 스트림이 AuthAuthenticated 발행
    } on FirebaseAuthException catch (e) {
      // 팝업을 사용자가 직접 닫은 경우는 에러가 아님
      if (e.code == 'popup-closed-by-user' ||
          e.code == 'cancelled-popup-request') {
        emit(AuthUnauthenticated());
      } else {
        emit(AuthError(_toKoreanError(e)));
      }
    } catch (e) {
      emit(AuthError('로그인 오류: $e'));
    }
  }

  String _toKoreanError(FirebaseAuthException e) {
    switch (e.code) {
      case 'operation-not-allowed':
        return 'Google 로그인이 비활성화되어 있습니다.\n'
            'Firebase Console → Authentication → Sign-in methods에서 Google을 활성화해주세요.';
      case 'unauthorized-domain':
        return '현재 도메인이 Firebase 프로젝트에 등록되지 않았습니다.\n'
            'Firebase Console → Authentication → Settings → Authorized domains에서 추가해주세요.';
      case 'popup-blocked':
        return '팝업이 차단되었습니다. 브라우저 팝업 차단을 해제해주세요.';
      default:
        return '로그인 실패 [${e.code}]\n${e.message ?? ''}';
    }
  }

  Future<void> _onGuestSignIn(
    AuthGuestSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      await _repo.signInAnonymously();
    } catch (e) {
      emit(AuthError('익명 로그인 실패: $e\nFirebase Console에서 Anonymous 로그인을 활성화해주세요.'));
    }
  }

  Future<void> _onSignOut(
    AuthSignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await _repo.signOut();
    // 로그아웃 후 AuthUserChanged 스트림이 자동으로 AuthUnauthenticated 발행
  }

  void _onUserChanged(
    AuthUserChanged event,
    Emitter<AuthState> emit,
  ) {
    if (event.user != null) {
      emit(AuthAuthenticated(event.user!));
    } else {
      emit(AuthUnauthenticated());
    }
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}
