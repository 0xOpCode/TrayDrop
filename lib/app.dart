import 'package:flutter/material.dart';
import 'package:traydrop/routing/app_router.dart';
import 'package:traydrop/theme/app_theme.dart';

class TrayDropApp extends StatelessWidget {
  const TrayDropApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'TrayDrop',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      routerConfig: appRouter,
    );
  }
}
