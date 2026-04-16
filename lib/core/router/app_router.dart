import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:split_us/core/utils/responsive.dart';
import 'package:split_us/presentation/pages/admin_page.dart';
import 'package:split_us/presentation/pages/group_detail_page.dart';
import 'package:split_us/presentation/pages/home_page.dart';
import 'package:split_us/presentation/pages/login_page.dart';

/// Firebase auth 상태 변화를 GoRouter에 전달하는 Notifier
class _AuthStateNotifier extends ChangeNotifier {
  _AuthStateNotifier() {
    _sub = FirebaseAuth.instance
        .authStateChanges()
        .listen((_) => notifyListeners());
  }

  StreamSubscription<User?>? _sub;

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

final _authNotifier = _AuthStateNotifier();

final GoRouter appRouter = GoRouter(
  refreshListenable: _authNotifier,
  redirect: (context, state) {
    final isLoggedIn = FirebaseAuth.instance.currentUser != null;
    final location = state.matchedLocation;
    final isLoginRoute = location == '/login';
    final isAdminRoute = location == '/admin';

    // /admin은 debug 빌드에서만 접근 가능 — release에서는 홈으로
    if (isAdminRoute && !kDebugMode) return '/';

    if (!isLoggedIn && !isLoginRoute) return '/login';
    if (isLoggedIn && isLoginRoute) return '/';
    return null;
  },
  routes: [
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginPage(),
    ),
    GoRoute(
      path: '/',
      builder: (context, state) => const HomePage(),
    ),
    GoRoute(
      path: '/admin',
      builder: (context, state) => const AdminPage(),
    ),
    GoRoute(
      path: '/group/:groupId',
      builder: (context, state) {
        final groupId = state.pathParameters['groupId']!;
        // 웹: 사이드바+패널 레이아웃으로 해당 그룹 바로 열기
        // 모바일: GroupDetailPage를 스택에 push
        if (Responsive.isWeb(context)) {
          return HomePage(initialGroupId: groupId);
        }
        return GroupDetailRoute(groupId: groupId);
      },
    ),
  ],
);
