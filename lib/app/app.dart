import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../features/auth/data/local_auth_service.dart';
import '../features/auth/domain/auth_service.dart';
import '../features/auth/presentation/auth_gate.dart';

class SpellStreakApp extends StatelessWidget {
  const SpellStreakApp({super.key, this.authService});

  final AuthService? authService;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SpellStreak',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: AuthGate(authService: authService ?? LocalAuthService()),
    );
  }
}
