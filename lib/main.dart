import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:split_us/core/router/app_router.dart';
import 'package:split_us/core/theme/app_theme.dart';
import 'package:split_us/core/widgets/offline_banner.dart';
import 'package:split_us/data/repositories/auth_repository.dart';
import 'package:split_us/data/repositories/expense_repository.dart';
import 'package:split_us/data/repositories/group_repository.dart';
import 'package:split_us/data/repositories/member_repository.dart';
import 'package:split_us/data/repositories/settlement_repository.dart';
import 'package:split_us/firebase_options.dart';
import 'package:split_us/presentation/blocs/auth/auth_bloc.dart';
import 'package:split_us/presentation/blocs/auth/auth_state.dart';
import 'package:split_us/presentation/blocs/group/group_bloc.dart';
import 'package:split_us/presentation/blocs/group/group_event.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Firestore 오프라인 캐시 활성화
  // 오프라인에서 캐시된 데이터 읽기 가능, 쓰기는 온라인 복귀 시 자동 반영
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  // Firebase Web: IndexedDB에서 auth 상태 복원 완료까지 대기
  await FirebaseAuth.instance.authStateChanges().first;

  // debug 빌드: 로그인 없이 자동 익명 로그인
  if (kDebugMode && FirebaseAuth.instance.currentUser == null) {
    await FirebaseAuth.instance.signInAnonymously();
  }

  runApp(const SplitUsApp());
}

class SplitUsApp extends StatelessWidget {
  const SplitUsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider(create: (_) => AuthRepository()),
        RepositoryProvider(create: (_) => GroupRepository()),
        RepositoryProvider(create: (_) => MemberRepository()),
        RepositoryProvider(create: (_) => ExpenseRepository()),
        RepositoryProvider(create: (_) => SettlementRepository()),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (ctx) => AuthBloc(ctx.read<AuthRepository>()),
          ),
          // GroupBloc은 LoadGroups 이벤트를 받기 전까지 대기
          BlocProvider(
            create: (ctx) => GroupBloc(ctx.read<GroupRepository>()),
          ),
        ],
        child: BlocListener<AuthBloc, AuthState>(
          listener: (context, state) {
            if (state is AuthAuthenticated) {
              // 로그인 완료 → 해당 유저의 그룹만 로드
              context
                  .read<GroupBloc>()
                  .add(LoadGroups(state.user.uid));
            }
          },
          child: MaterialApp.router(
            routerConfig: appRouter,
            title: 'SplitUs',
            theme: AppTheme.light(),
            debugShowCheckedModeBanner: false,
            builder: (context, child) =>
                OfflineBanner(child: child ?? const SizedBox()),
          ),
        ),
      ),
    );
  }
}
