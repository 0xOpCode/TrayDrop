import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:traydrop/features/home/presentation/home_shell_screen.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: <RouteBase>[
    GoRoute(
      path: '/',
      builder: (BuildContext context, GoRouterState state) =>
          const HomeShellScreen(),
    ),
  ],
);
