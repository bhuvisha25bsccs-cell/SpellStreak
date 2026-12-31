import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../features/auth/data/supabase_auth_service.dart';
import '../features/auth/domain/auth_service.dart';
import '../features/auth/presentation/auth_gate.dart';
import '../features/notifications/domain/notification_preference_repository.dart';
import '../features/challenge/domain/daily_challenge_repository.dart';
import '../features/learning/domain/learning_repository.dart';
import '../features/profile/domain/profile_repository.dart';

class SpellStreakApp extends StatelessWidget {
  const SpellStreakApp({
    super.key,
    this.authService,
    this.profileRepository,
    this.learningRepository,
    this.notificationRepository,
    this.dailyChallengeRepository,
  });

  final AuthService? authService;
  final ProfileRepository? profileRepository;
  final LearningRepository? learningRepository;
  final NotificationPreferenceRepository? notificationRepository;
  final DailyChallengeRepository? dailyChallengeRepository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SpellStreak',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: AuthGate(
        authService: authService ?? SupabaseAuthService(),
        profileRepository: profileRepository,
        learningRepository: learningRepository,
        notificationRepository: notificationRepository,
        dailyChallengeRepository: dailyChallengeRepository,
      ),
    );
  }
}
