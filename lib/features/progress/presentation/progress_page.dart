import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/playful_card.dart';
import '../../../core/widgets/playful_icon.dart';
import '../../auth/domain/auth_account.dart';
import '../../learning/domain/learning_repository.dart';
import '../../practice/data/word_database.dart';
import '../../profile/domain/profile_repository.dart';
import '../domain/progress_snapshot.dart';

class ProgressPage extends StatefulWidget {
  const ProgressPage({
    super.key,
    required this.account,
    required this.learningRepository,
    required this.profileRepository,
  });

  final AuthAccount account;
  final LearningRepository learningRepository;
  final ProfileRepository profileRepository;

  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  List<AuthAccount> _children = [];
  AuthAccount? _selectedChild;
  ProgressSnapshot? _snapshot;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.account.isChild) {
      await _loadChild(widget.account);
    } else {
      try {
        final children = await widget.profileRepository.linkedChildren(
          widget.account,
        );
        if (!mounted) return;
        setState(() {
          _children = children;
          _loading = false;
        });
      } on ProfilePermissionException catch (error) {
        if (!mounted) return;
        setState(() {
          _error = error.message;
          _loading = false;
        });
      } on Exception {
        if (!mounted) return;
        setState(() {
          _error =
              'Could not load progress. Check your connection and try again.';
          _loading = false;
        });
      }
    }
  }

  Future<void> _loadChild(AuthAccount child) async {
    final results = await widget.learningRepository.loadResults(child);
    final snapshot = ProgressSnapshot.fromResults(
      results: results,
      words: WordDatabase.words,
      now: DateTime.now(),
    );
    if (!mounted) return;
    setState(() {
      _selectedChild = child;
      _snapshot = snapshot;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Progress',
      subtitle: 'See learning growth one word at a time.',
      icon: Icons.insights_rounded,
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Text(_error!)
          : widget.account.isGuardian && _selectedChild == null
          ? _ChildPicker(
              children: _children,
              onChoose: (child) async {
                setState(() => _loading = true);
                await _loadChild(child);
              },
            )
          : _SnapshotView(snapshot: _snapshot!),
    );
  }
}

class _ChildPicker extends StatelessWidget {
  const _ChildPicker({required this.children, required this.onChoose});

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
        const SizedBox(height: AppSpacing.xxl),
        if (children.isEmpty)
          const PlayfulCard(child: Text('No linked child accounts yet.'))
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

class _SnapshotView extends StatelessWidget {
  const _SnapshotView({required this.snapshot});

  final ProgressSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                label: 'Words today',
                value: '${snapshot.todayWords}',
                icon: Icons.menu_book_rounded,
              ),
            ),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: _MetricCard(
                label: 'Today accuracy',
                value: '${(snapshot.todayAccuracy * 100).round()}%',
                icon: Icons.gps_fixed_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                label: 'Correct',
                value: '${snapshot.todayCorrect}',
                icon: Icons.check_circle_rounded,
              ),
            ),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: _MetricCard(
                label: 'Incorrect',
                value: '${snapshot.todayIncorrect}',
                icon: Icons.cancel_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxl),
        PlayfulCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Answer streak',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Correct answer streak: ${snapshot.correctAnswerStreak}'),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Incorrect answer streak: ${snapshot.incorrectAnswerStreak}',
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        PlayfulCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Daily / weekly progress',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Today: ${snapshot.todayAttempts} attempts • ${snapshot.todayCorrect} correct',
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'This week: ${snapshot.weekAttempts} attempts • ${snapshot.weekCorrect} correct • ${(snapshot.weekAccuracy * 100).round()}% accuracy',
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        Text(
          'Category performance',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (snapshot.categoryPerformance.isEmpty)
          const PlayfulCard(child: Text('No category attempts yet.'))
        else
          for (final category in snapshot.categoryPerformance) ...[
            PlayfulCard(
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      category.category,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    '${category.correct}/${category.attempts} • ${(category.accuracy * 100).round()}%',
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        const SizedBox(height: AppSpacing.xxl),
        Text(
          'Difficult words',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (snapshot.difficultWords.isEmpty)
          const PlayfulCard(
            child: Text('No difficult words yet. Keep practicing!'),
          )
        else
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final word in snapshot.difficultWords)
                Chip(label: Text(word)),
            ],
          ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return PlayfulCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          PlayfulIcon(
            icon: icon,
            background: AppTheme.skyBlue,
            foreground: AppTheme.ink,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          Text(label, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
