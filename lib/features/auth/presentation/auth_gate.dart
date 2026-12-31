import 'package:flutter/material.dart';

import '../../../app/app_shell.dart';
import '../../learning/data/local_learning_repository.dart';
import '../../learning/domain/learning_repository.dart';
import '../../challenge/data/local_daily_challenge_repository.dart';
import '../../challenge/domain/daily_challenge_repository.dart';
import '../../profile/data/local_profile_repository.dart';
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
    this.dailyChallengeRepository,
  });

  final AuthService authService;
  final ProfileRepository? profileRepository;
  final LearningRepository? learningRepository;
  final DailyChallengeRepository? dailyChallengeRepository;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final ProfileRepository _profileRepository;
  late final LearningRepository _learningRepository;
  late final DailyChallengeRepository _dailyChallengeRepository;
  AuthAccount? _account;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _profileRepository =
        widget.profileRepository ??
        LocalProfileRepository(authService: widget.authService);
    _learningRepository =
        widget.learningRepository ?? LocalLearningRepository();
    _dailyChallengeRepository =
        widget.dailyChallengeRepository ??
        LocalDailyChallengeRepository(learningRepository: _learningRepository);
    _restore();
  }

  Future<void> _restore() async {
    final account = await widget.authService.restoreSession();
    if (!mounted) return;
    setState(() {
      _account = account;
      _loading = false;
    });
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
        onAuth: (account) => setState(() => _account = account),
      );
    }
    return AppShell(
      account: account,
      onLogout: _logout,
      profileRepository: _profileRepository,
      learningRepository: _learningRepository,
      dailyChallengeRepository: _dailyChallengeRepository,
    );
  }
}
