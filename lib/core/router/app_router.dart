import 'package:go_router/go_router.dart';
import 'package:split_us/core/utils/responsive.dart';
import 'package:split_us/presentation/pages/group_detail_page.dart';
import 'package:split_us/presentation/pages/home_page.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const HomePage(),
    ),
    GoRoute(
      path: '/group/:groupId',
      builder: (context, state) {
        final groupId = state.pathParameters['groupId']!;
        // 웹: 사이드바+패널 레이아웃으로 해당 그룹 바로 열기
        // 모바일: GroupDetailPage를 스택에 push오
        if (Responsive.isWeb(context)) {
          return HomePage(initialGroupId: groupId);
        }
        return GroupDetailRoute(groupId: groupId);
      },
    ),
  ],
);
