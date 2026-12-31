import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/entrance_fade.dart';
import '../../../core/widgets/playful_button.dart';
import '../../../core/widgets/playful_card.dart';
import '../../../core/widgets/playful_icon.dart';
import '../../auth/domain/auth_account.dart';
import '../../challenge/domain/daily_challenge.dart';
import '../../challenge/domain/daily_challenge_repository.dart';
import '../../learning/domain/learning_progress.dart';
import '../../learning/domain/learning_repository.dart';
import '../../practice/data/repositories/local_practice_repository.dart';
import '../../practice/domain/entities/practice_word.dart';
import '../../practice/domain/repositories/practice_repository.dart';
import '../../profile/domain/child_profile.dart';
import '../../profile/domain/profile_repository.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.account,
    required this.profileRepository,
    required this.learningRepository,
    required this.dailyChallengeRepository,
    this.repository = const LocalPracticeRepository(),
    this.onStartPractice,
    this.onStartGames,
    this.onStartChallenge,
  });

  final AuthAccount account;
  final ProfileRepository profileRepository;
  final LearningRepository learningRepository;
  final DailyChallengeRepository dailyChallengeRepository;
  final PracticeRepository repository;
  final VoidCallback? onStartPractice;
  final VoidCallback? onStartGames;
  final VoidCallback? onStartChallenge;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  ChildProfile? _profile;
  AuthAccount? _selectedChild;
  List<AuthAccount> _children = [];
  LearningProgress _progress = const LearningProgress();
  DailyChallenge? _dailyChallenge;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      if (widget.account.isChild) {
        await _loadChild(widget.account);
      } else {
        final children = await widget.profileRepository.linkedChildren(
          widget.account,
        );
        if (!mounted) return;
        setState(() {
          _children = children;
          _loading = false;
        });
      }
    } on ProfilePermissionException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  Future<void> _loadChild(AuthAccount child) async {
    final profile = await widget.profileRepository.loadProfile(
      requester: widget.account,
      targetAccountId: child.id,
    );
    final progress = await widget.learningRepository.loadProgress(child);
    final challenge = await widget.dailyChallengeRepository.loadChallenge(
      child: child,
      grade: profile.grade,
    );
    if (!mounted) return;
    setState(() {
      _selectedChild = child;
      _profile = profile;
      _progress = progress;
      _dailyChallenge = challenge;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final word =
        _dailyChallenge?.word ??
        widget.repository.getDailyWord(grade: _profile?.grade ?? 1);
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xxl,
            AppSpacing.xxxl,
            AppSpacing.xxl,
            AppSpacing.huge,
          ),
          children: [
            if (_loading)
              const Padding(
                padding: EdgeInsets.only(top: 160),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Text(_error!, style: TextStyle(color: colors.error))
            else if (widget.account.isGuardian && _selectedChild == null)
              _GuardianChildPicker(
                children: _children,
                onChoose: (child) async {
                  setState(() => _loading = true);
                  await _loadChild(child);
                },
              )
            else ...[
              EntranceFade(
                child: Row(
                  children: [
                    PlayfulIcon(
                      icon: _avatarIcon(_profile?.avatar ?? 'smile'),
                      background: AppTheme.royalBlue,
                      foreground: AppTheme.white,
                      size: 46,
                      iconSize: 24,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        widget.account.isGuardian
                            ? '${_selectedChild!.name}\'s dashboard'
                            : 'SpellStreak',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.huge),
              EntranceFade(
                delay: const Duration(milliseconds: 80),
                child: Text(
                  _profile == null
                      ? 'A little practice,\na stronger streak.'
                      : 'Hi ${_profile!.name}! Ready to learn?',
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w700, height: 1.15),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              EntranceFade(
                delay: const Duration(milliseconds: 140),
                child: Text(
                  _profile == null
                      ? 'Build your spelling skills one word at a time.'
                      : 'Grade ${_profile!.grade} • ${_focusLabel(_profile!.focus)}',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: colors.onSurface.withValues(alpha: 0.72),
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xxxl),
              EntranceFade(
                delay: const Duration(milliseconds: 220),
                child: _StatsRow(progress: _progress, profile: _profile),
              ),
              const SizedBox(height: AppSpacing.xxl),
              EntranceFade(
                delay: const Duration(milliseconds: 300),
                child: _DailyChallengeCard(
                  word: word,
                  profile: _profile,
                  progress: _progress,
                  onStartPractice: widget.onStartPractice,
                  onStartGames: widget.onStartGames,
                  onStartChallenge: widget.onStartChallenge,
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              EntranceFade(
                delay: const Duration(milliseconds: 380),
                child: _AchievementCard(progress: _progress),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GuardianChildPicker extends StatelessWidget {
  const _GuardianChildPicker({required this.children, required this.onChoose});

  final List<AuthAccount> children;
  final Future<void> Function(AuthAccount) onChoose;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Choose a linked child',
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'View that child’s dashboard, progress, streak, and achievements.',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: AppSpacing.xxl),
        if (children.isEmpty)
          const PlayfulCard(
            child: Text(
              'No linked child accounts yet. A child must register using your guardian email and password.',
            ),
          )
        else
          for (final child in children) ...[
            PlayfulCard(
              child: ListTile(
                leading: const PlayfulIcon(
                  icon: Icons.face_rounded,
                  background: AppTheme.skyBlue,
                  foreground: AppTheme.ink,
                ),
                title: Text(child.name),
                subtitle: Text(child.email),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => onChoose(child),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
      ],
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.progress, required this.profile});

  final LearningProgress progress;
  final ChildProfile? profile;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            icon: Icons.local_fire_department_rounded,
            value: '${progress.streak}',
            label: 'day streak',
            color: AppTheme.sunnyYellow,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: _StatCard(
            icon: Icons.star_rounded,
            value: '${progress.stars}',
            label: 'stars',
            color: AppTheme.skyBlue,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: _StatCard(
            icon: Icons.menu_book_rounded,
            value: '${progress.wordsLearned}',
            label: 'words',
            color: AppTheme.royalBlue,
            foreground: AppTheme.white,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    this.foreground = AppTheme.ink,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color color;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return PlayfulCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.lg,
      ),
      child: Column(
        children: [
          PlayfulIcon(
            icon: icon,
            background: color,
            foreground: foreground,
            size: 42,
            iconSize: 24,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _DailyChallengeCard extends StatelessWidget {
  const _DailyChallengeCard({
    required this.word,
    required this.profile,
    required this.progress,
    this.onStartPractice,
    this.onStartGames,
    this.onStartChallenge,
  });

  final PracticeWord word;
  final ChildProfile? profile;
  final LearningProgress progress;
  final VoidCallback? onStartPractice;
  final VoidCallback? onStartGames;
  final VoidCallback? onStartChallenge;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final goal = profile?.dailyGoal ?? 5;
    final progressValue = progress.progressFor(goal);
    return PlayfulCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const PlayfulIcon(
                icon: Icons.today_rounded,
                background: AppTheme.sunnyYellow,
                foreground: AppTheme.ink,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  'Daily challenge',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxl),
          Text(
            word.word,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: AppTheme.royalBlue,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(word.meaning),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Example: ${word.exampleSentence}',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontStyle: FontStyle.italic),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            '${word.category} • ${word.difficulty.name}',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: AppSpacing.xxl),
          Text(
            '${progress.dailyCompleted} of $goal words today',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progressValue,
              minHeight: 10,
              backgroundColor: colors.surfaceContainerHighest,
              color: AppTheme.royalBlue,
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          PlayfulButton(
            label: 'Start daily challenge',
            onPressed: onStartChallenge ?? onStartPractice ?? () {},
          ),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton.icon(
            onPressed: onStartPractice ?? () {},
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Start practice'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton.icon(
            onPressed: onStartGames ?? () {},
            icon: const Icon(Icons.extension_rounded),
            label: const Text('Play a game'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AchievementCard extends StatelessWidget {
  const _AchievementCard({required this.progress});

  final LearningProgress progress;

  @override
  Widget build(BuildContext context) {
    final achievements = progress.achievements;
    return PlayfulCard(
      color: Theme.of(context).colorScheme.tertiaryContainer,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const PlayfulIcon(
                icon: Icons.emoji_events_rounded,
                background: AppTheme.sunnyYellow,
                foreground: AppTheme.ink,
              ),
              const SizedBox(width: AppSpacing.md),
              Text(
                'Achievements',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            achievements.isEmpty
                ? 'Complete your first challenge to earn an achievement.'
                : achievements.join(' • '),
          ),
        ],
      ),
    );
  }
}

IconData _avatarIcon(String avatar) => switch (avatar) {
  'star' => Icons.star_rounded,
  'rocket' => Icons.rocket_rounded,
  'book' => Icons.menu_book_rounded,
  _ => Icons.sentiment_satisfied_rounded,
};

String _focusLabel(LearningFocus focus) => switch (focus) {
  LearningFocus.mixed => 'Mixed practice',
  LearningFocus.phonics => 'Phonics',
  LearningFocus.vocabulary => 'Vocabulary',
  LearningFocus.spelling => 'Spelling',
};
