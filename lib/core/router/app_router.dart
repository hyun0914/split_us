import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:split_us/core/auth/auth_state_notifier.dart';
import 'package:split_us/core/utils/responsive.dart';
import 'package:split_us/presentation/pages/admin_page.dart';
import 'package:split_us/presentation/pages/group_detail_page.dart';
import 'package:split_us/presentation/pages/home_page.dart';
import 'package:split_us/presentation/pages/login_page.dart';

final GoRouter appRouter = GoRouter(
  refreshListenable: AuthStateNotifier.instance,
  redirect: (context, state) {
    final user = FirebaseAuth.instance.currentUser;
    final isLoggedIn = user != null;
    final isAnon = user?.isAnonymous ?? false;
    final isPaused = AuthStateNotifier.instance.devSessionPaused;
    final location = state.matchedLocation;
    final isLoginRoute = location == '/login';
    final isAdminRoute = location == '/admin';

    // /admin은 debug 빌드에서만 접근 가능
    if (isAdminRoute && !kDebugMode) return '/';

    // 익명 세션 pause 중 → 로그인 페이지 허용 (Firebase 세션은 살아있음)
    if (isAnon && isPaused && isLoginRoute) return null;

    if (!isLoggedIn && !isLoginRoute) return '/login';
    if (isLoggedIn && !isPaused && isLoginRoute) return '/';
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
        if (Responsive.isWeb(context)) {
          return HomePage(initialGroupId: groupId);
        }
        return GroupDetailRoute(groupId: groupId);
      },
    ),
  ],
);
