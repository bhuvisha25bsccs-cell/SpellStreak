import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/playful_card.dart';
import '../../../core/widgets/playful_icon.dart';
import '../../auth/domain/auth_account.dart';
import '../../challenge/domain/daily_challenge.dart';
import '../../challenge/domain/daily_challenge_repository.dart';
import '../../learning/domain/learning_repository.dart';
import '../../practice/data/word_database.dart';
import '../../profile/domain/profile_repository.dart';
import '../domain/progress_snapshot.dart';

class ParentDashboardPage extends StatefulWidget {
  const ParentDashboardPage({
    super.key,
    required this.account,
    required this.profileRepository,
    required this.learningRepository,
    required this.challengeRepository,
    required this.onManageProfiles,
  });

  final AuthAccount account;
  final ProfileRepository profileRepository;
  final LearningRepository learningRepository;
  final DailyChallengeRepository challengeRepository;
  final VoidCallback onManageProfiles;

  @override
  State<ParentDashboardPage> createState() => _ParentDashboardPageState();
}

class _ParentDashboardPageState extends State<ParentDashboardPage> {
  final List<_ChildReport> _reports = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!widget.account.isGuardian) {
      setState(() {
        _error = 'Only a parent or guardian can open this dashboard.';
        _loading = false;
      });
      return;
    }
    try {
      final children = await widget.profileRepository.linkedChildren(
        widget.account,
      );
      for (final child in children) {
        final profile = await widget.profileRepository.loadProfile(
          requester: widget.account,
          targetAccountId: child.id,
        );
        final results = await widget.learningRepository.loadResults(child);
        final snapshot = ProgressSnapshot.fromResults(
          results: results,
          words: WordDatabase.words,
          now: DateTime.now(),
        );
        final status = await widget.challengeRepository.loadStatus(child);
        final practiceSeconds = results.fold<int>(
          0,
          (total, result) => total + result.durationSeconds,
        );
        _reports.add(
          _ChildReport(
            child: child,
            name: profile.name,
            grade: profile.grade,
            avatar: profile.avatar,
            snapshot: snapshot,
            practiceSeconds: practiceSeconds,
            challengeStatus: status,
          ),
        );
      }
      if (!mounted) return;
      setState(() => _loading = false);
    } on ProfilePermissionException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } on Exception {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load parent dashboard. Check your connection and try again.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Parent Dashboard',
      subtitle: 'Linked children learning reports',
      icon: Icons.dashboard_rounded,
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Text(_error!)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PlayfulButton(
                  label: 'Manage child profiles',
                  icon: Icons.manage_accounts_rounded,
                  onPressed: widget.onManageProfiles,
                ),
                const SizedBox(height: AppSpacing.xxl),
                if (_reports.isEmpty)
                  const PlayfulCard(
                    child: Text(
                      'No linked children yet. A child must register using your guardian email and password.',
                    ),
                  )
                else
                  for (final report in _reports) ...[
                    _ChildReportCard(report: report),
                    const SizedBox(height: AppSpacing.xxl),
                  ],
              ],
            ),
    );
  }
}

class _ChildReport {
  const _ChildReport({
    required this.child,
    required this.name,
    required this.grade,
    required this.avatar,
    required this.snapshot,
    required this.practiceSeconds,
    required this.challengeStatus,
  });

  final AuthAccount child;
  final String name;
  final int grade;
  final String avatar;
  final ProgressSnapshot snapshot;
  final int practiceSeconds;
  final DailyChallengeStatus? challengeStatus;
}

class _ChildReportCard extends StatelessWidget {
  const _ChildReportCard({required this.report});

  final _ChildReport report;

  @override
  Widget build(BuildContext context) {
    final snapshot = report.snapshot;
    final minutes = (report.practiceSeconds / 60).round();
    return PlayfulCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              PlayfulIcon(
                icon: _avatarIcon(report.avatar),
                background: AppTheme.skyBlue,
                foreground: AppTheme.ink,
                size: 56,
                iconSize: 30,
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.name,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text('Grade ${report.grade}'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxl),
          Text(
            'Accuracy: ${(snapshot.todayAccuracy * 100).round()}% today • ${(snapshot.weekAccuracy * 100).round()}% this week',
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('Practice time: $minutes minutes'),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Challenge: ${report.challengeStatus?.completed == true ? "Completed today" : "Not completed today"}',
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Challenge points: ${report.challengeStatus?.points ?? 0} • streak ${report.challengeStatus?.streak ?? 0}',
          ),
          const SizedBox(height: AppSpacing.xxl),
          Text(
            'Learning report',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Today: ${snapshot.todayAttempts} attempts • ${snapshot.todayCorrect} correct • ${snapshot.todayIncorrect} incorrect',
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Week: ${snapshot.weekAttempts} attempts • ${snapshot.weekCorrect} correct',
          ),
          const SizedBox(height: AppSpacing.lg),
          if (snapshot.categoryPerformance.isEmpty)
            const Text('No category performance yet.')
          else
            for (final category in snapshot.categoryPerformance)
              Text(
                '${category.category}: ${category.correct}/${category.attempts} • ${(category.accuracy * 100).round()}%',
              ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Difficult words: ${snapshot.difficultWords.isEmpty ? "None" : snapshot.difficultWords.join(", ")}',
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
