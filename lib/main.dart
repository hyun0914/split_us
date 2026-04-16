import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:split_us/core/router/app_router.dart';
import 'package:split_us/core/theme/app_theme.dart';
import 'package:split_us/data/repositories/expense_repository.dart';
import 'package:split_us/data/repositories/group_repository.dart';
import 'package:split_us/data/repositories/member_repository.dart';
import 'package:split_us/firebase_options.dart';
import 'package:split_us/presentation/blocs/group/group_bloc.dart';
import 'package:split_us/presentation/blocs/group/group_event.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const SplitUsApp());
}

class SplitUsApp extends StatelessWidget {
  const SplitUsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider(create: (_) => GroupRepository()),
        RepositoryProvider(create: (_) => MemberRepository()),
        RepositoryProvider(create: (_) => ExpenseRepository()),
      ],
      child: BlocProvider(
        create: (ctx) => GroupBloc(ctx.read<GroupRepository>())
          ..add(const LoadGroups()),
        child: MaterialApp.router(
          routerConfig: appRouter,
          title: 'SplitUs',
          theme: AppTheme.light(),
          debugShowCheckedModeBanner: false,
        ),
      ),
    );
  }
}
