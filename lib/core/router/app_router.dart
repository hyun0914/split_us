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
    final location = state.matchedLocation;
    final isLoginRoute = location == '/login';
    final isAdminRoute = location == '/admin';

    // /admin은 debug 빌드에서만 접근 가능
    if (isAdminRoute && !kDebugMode) return '/';

    // 게스트 세션이 항상 자동으로 만들어지므로 user는 보통 null이 아니지만,
    // 초기화 경합 등 예외 상황을 대비한 안전장치
    if (user == null && !isLoginRoute) return '/login';

    // /login은 계정 연결(Google) 화면으로, 로그인 여부와 무관하게 접근 가능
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
