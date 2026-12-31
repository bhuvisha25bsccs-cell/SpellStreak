import 'package:flutter/material.dart';

import '../../../app/app_shell.dart';
import '../../learning/data/supabase_learning_repository.dart';
import '../../learning/domain/learning_repository.dart';
import '../../notifications/data/supabase_notification_preference_repository.dart';
import '../../notifications/data/notification_service.dart';
import '../../notifications/domain/notification_preference_repository.dart';
import '../../notifications/domain/notification_preferences.dart';
import '../../challenge/data/supabase_daily_challenge_repository.dart';
import '../../challenge/domain/daily_challenge_repository.dart';
import '../../profile/data/supabase_profile_repository.dart';
import '../../profile/domain/profile_repository.dart';
import '../domain/auth_account.dart';
import '../domain/auth_service.dart';
import 'auth_page.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({
    super.key,
    required this.authService,
    this.profileRepository,
    this.learningRepository,
    this.notificationRepository,
    this.dailyChallengeRepository,
  });

  final AuthService authService;
  final ProfileRepository? profileRepository;
  final LearningRepository? learningRepository;
  final NotificationPreferenceRepository? notificationRepository;
  final DailyChallengeRepository? dailyChallengeRepository;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final ProfileRepository _profileRepository;
  late final LearningRepository _learningRepository;
  late final NotificationPreferenceRepository _notificationRepository;
  late final DailyChallengeRepository _dailyChallengeRepository;
  AuthAccount? _account;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _profileRepository =
        widget.profileRepository ??
        SupabaseProfileRepository(authService: widget.authService);
    _learningRepository =
        widget.learningRepository ?? SupabaseLearningRepository();
    _notificationRepository =
        widget.notificationRepository ??
        SupabaseNotificationPreferenceRepository(
          authService: widget.authService,
        );
    _dailyChallengeRepository =
        widget.dailyChallengeRepository ??
        SupabaseDailyChallengeRepository(
          learningRepository: _learningRepository,
        );
    _restore();
  }

  Future<void> _restore() async {
    try {
      final account = await widget.authService.restoreSession();
      if (!mounted) return;
      setState(() {
        _account = account;
        _loading = false;
      });
      if (account != null) await _syncNotifications(account);
    } on Exception {
      if (!mounted) return;
      setState(() {
        _account = null;
        _loading = false;
      });
    }
  }

  Future<void> _syncNotifications(AuthAccount account) async {
    if (account.isGuardian) {
      final all = await _notificationRepository.linkedPreferences(account);
      var aggregate = const NotificationPreferences();
      for (final preferences in all.values) {
        aggregate = aggregate.copyWith(
          dailyPractice: aggregate.dailyPractice || preferences.dailyPractice,
          unfinishedChallenge:
              aggregate.unfinishedChallenge || preferences.unfinishedChallenge,
          streak: aggregate.streak || preferences.streak,
          achievement: aggregate.achievement || preferences.achievement,
        );
      }
      await NotificationService.sync(aggregate);
    } else {
      final preferences = await _notificationRepository.loadForChild(
        requester: account,
        targetChildId: account.id,
      );
      await NotificationService.sync(preferences);
    }
  }

  Future<void> _logout() async {
    await widget.authService.logout();
    if (!mounted) return;
    setState(() => _account = null);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final account = _account;
    if (account == null) {
      return AuthPage(
        authService: widget.authService,
        onAuth: (account) async {
          setState(() => _account = account);
          await _syncNotifications(account);
        },
      );
    }
    return AppShell(
      account: account,
      onLogout: _logout,
      profileRepository: _profileRepository,
      learningRepository: _learningRepository,
      notificationRepository: _notificationRepository,
      dailyChallengeRepository: _dailyChallengeRepository,
    );
  }
}
