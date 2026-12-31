import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/playful_card.dart';
import '../../../core/widgets/playful_icon.dart';
import '../../auth/domain/auth_account.dart';
import '../domain/competition.dart';
import '../domain/competition_repository.dart';

class LeaderboardPage extends StatefulWidget {
  const LeaderboardPage({
    super.key,
    required this.account,
    required this.repository,
    required this.grade,
  });

  final AuthAccount account;
  final CompetitionRepository repository;
  final int grade;

  @override
  State<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends State<LeaderboardPage> {
  List<LeaderboardEntry> _entries = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final entries = await widget.repository.loadLeaderboard(
        grade: widget.grade,
      );
      if (!mounted) return;
      setState(() {
        _entries = entries;
        _loading = false;
      });
    } on Exception {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Grade ${widget.grade} Leaderboard',
      subtitle: 'Verified daily competition points',
      icon: Icons.leaderboard_rounded,
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _entries.isEmpty
          ? const PlayfulCard(
              child: Text(
                'No verified entries yet. Complete today’s competition to join the board.',
              ),
            )
          : Column(
              children: [
                for (final entry in _entries) ...[
                  PlayfulCard(
                    child: Row(
                      children: [
                        SizedBox(
                          width: 36,
                          child: Text(
                            '#${entry.rank}',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        PlayfulIcon(
                          icon: _avatarIcon(entry.avatar),
                          background: entry.rank == 1
                              ? AppTheme.sunnyYellow
                              : AppTheme.skyBlue,
                          foreground: AppTheme.ink,
                        ),
                        const SizedBox(width: AppSpacing.lg),
                        Expanded(
                          child: Text(
                            entry.displayName,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Text(
                          '${entry.verifiedPoints} pts',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: AppTheme.royalBlue,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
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
