import 'package:flutter/material.dart';

import '../features/auth/domain/auth_account.dart';
import '../features/games/presentation/games_page.dart';
import '../features/games/presentation/listen_spell_page.dart';
import '../features/games/presentation/missing_letters_page.dart';
import '../features/games/presentation/word_scramble_page.dart';
import '../features/games/presentation/multiple_choice_quiz_page.dart';
import '../features/competition/presentation/daily_competition_page.dart';
import '../features/competition/presentation/leaderboard_page.dart';
import '../features/competition/data/supabase_competition_repository.dart';
import '../features/challenge/presentation/daily_challenge_page.dart';
import '../features/challenge/domain/daily_challenge_repository.dart';
import '../features/home/presentation/home_page.dart';
import '../features/learning/domain/learning_repository.dart';
import '../features/practice/presentation/practice_page.dart';
import '../features/profile/domain/profile_repository.dart';
import '../features/profile/presentation/profile_page.dart';
import '../features/streaks/presentation/streaks_page.dart';
import '../features/progress/presentation/progress_page.dart';
import '../features/progress/presentation/parent_dashboard_page.dart';
import '../features/notifications/domain/notification_preference_repository.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.account,
    required this.onLogout,
    required this.profileRepository,
    required this.learningRepository,
    required this.dailyChallengeRepository,
    required this.notificationRepository,
  });

  final AuthAccount account;
  final Future<void> Function() onLogout;
  final ProfileRepository profileRepository;
  final LearningRepository learningRepository;
  final DailyChallengeRepository dailyChallengeRepository;
  final NotificationPreferenceRepository notificationRepository;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final _controller = PageController();
  int _selectedIndex = 0;
  int _childGrade = 1;

  static const _destinations = [
    (icon: Icons.home_rounded, label: 'Home'),
    (icon: Icons.menu_book_rounded, label: 'Practice'),
    (icon: Icons.extension_rounded, label: 'Games'),
    (icon: Icons.local_fire_department_rounded, label: 'Streaks'),
    (icon: Icons.face_rounded, label: 'Profile'),
    (icon: Icons.insights_rounded, label: 'Progress'),
  ];

  @override
  void initState() {
    super.initState();
    _loadChildGrade();
  }

  Future<void> _loadChildGrade() async {
    if (!widget.account.isChild) return;
    final profile = await widget.profileRepository.loadProfile(
      requester: widget.account,
      targetAccountId: widget.account.id,
    );
    if (!mounted) return;
    setState(() => _childGrade = profile.grade);
  }

  void _goTo(int index) {
    if (index == _selectedIndex) return;
    _controller.animateToPage(
      index,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _openListenSpell() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ListenSpellPage(
          account: widget.account,
          learningRepository: widget.learningRepository,
          grade: _childGrade,
        ),
      ),
    );
  }

  Future<void> _openMissingLetters() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MissingLettersPage(
          account: widget.account,
          learningRepository: widget.learningRepository,
          grade: _childGrade,
        ),
      ),
    );
  }

  Future<void> _openWordScramble() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WordScramblePage(
          account: widget.account,
          learningRepository: widget.learningRepository,
          grade: _childGrade,
        ),
      ),
    );
  }

  Future<void> _openDailyChallenge() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DailyChallengePage(
          account: widget.account,
          repository: widget.dailyChallengeRepository,
          grade: _childGrade,
        ),
      ),
    );
  }

  Future<void> _openMultipleChoiceQuiz() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MultipleChoiceQuizPage(
          account: widget.account,
          learningRepository: widget.learningRepository,
          grade: _childGrade,
        ),
      ),
    );
  }

  Future<void> _openDailyCompetition() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DailyCompetitionPage(
          account: widget.account,
          repository: SupabaseCompetitionRepository(
            profileRepository: widget.profileRepository,
          ),
          grade: _childGrade,
        ),
      ),
    );
  }

  Future<void> _openParentDashboard() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ParentDashboardPage(
          account: widget.account,
          profileRepository: widget.profileRepository,
          learningRepository: widget.learningRepository,
          challengeRepository: widget.dailyChallengeRepository,
          onManageProfiles: () {
            Navigator.of(context).pop();
            _goTo(4);
          },
        ),
      ),
    );
  }

  Future<void> _openLeaderboard() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LeaderboardPage(
          account: widget.account,
          repository: SupabaseCompetitionRepository(
            profileRepository: widget.profileRepository,
          ),
          grade: _childGrade,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageView.builder(
        controller: _controller,
        onPageChanged: (index) => setState(() => _selectedIndex = index),
        physics: const BouncingScrollPhysics(),
        itemCount: _destinations.length,
        itemBuilder: (context, index) => switch (index) {
          0 => HomePage(
            account: widget.account,
            profileRepository: widget.profileRepository,
            learningRepository: widget.learningRepository,
            dailyChallengeRepository: widget.dailyChallengeRepository,
            onStartPractice: () => _goTo(1),
            onStartGames: () => _goTo(2),
            onStartChallenge: _openDailyChallenge,
          ),
          1 => PracticePage(
            grade: _childGrade,
            account: widget.account,
            learningRepository: widget.learningRepository,
          ),
          2 => GamesPage(
            onListenSpell: _openListenSpell,
            onMissingLetters: _openMissingLetters,
            onWordScramble: _openWordScramble,
            onMultipleChoiceQuiz: _openMultipleChoiceQuiz,
            onDailyCompetition: _openDailyCompetition,
            onLeaderboard: _openLeaderboard,
          ),
          3 => StreaksPage(
            account: widget.account,
            learningRepository: widget.learningRepository,
            profileRepository: widget.profileRepository,
          ),
          4 => ProfilePage(
            account: widget.account,
            onLogout: widget.onLogout,
            repository: widget.profileRepository,
            learningRepository: widget.learningRepository,
            notificationRepository: widget.notificationRepository,
            onParentDashboard: _openParentDashboard,
          ),
          5 => ProgressPage(
            account: widget.account,
            learningRepository: widget.learningRepository,
            profileRepository: widget.profileRepository,
          ),
          _ => const SizedBox.shrink(),
        },
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _goTo,
        animationDuration: const Duration(milliseconds: 260),
        height: 76,
        labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
        destinations: [
          for (final destination in _destinations)
            NavigationDestination(
              icon: Icon(destination.icon),
              selectedIcon: Icon(destination.icon, fill: 1),
              label: destination.label,
            ),
        ],
      ),
    );
  }
}
