import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/entrance_fade.dart';
import '../../../core/widgets/playful_button.dart';
import '../../../core/widgets/playful_card.dart';
import '../../../core/widgets/playful_icon.dart';
import '../../practice/data/repositories/local_practice_repository.dart';
import '../../practice/domain/entities/practice_word.dart';
import '../../practice/domain/repositories/practice_repository.dart';

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    this.repository = const LocalPracticeRepository(),
    this.onStartPractice,
  });

  final PracticeRepository repository;
  final VoidCallback? onStartPractice;

  @override
  Widget build(BuildContext context) {
    final word = repository.getDailyWord();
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
            EntranceFade(
              child: Row(
                children: [
                  const PlayfulIcon(
                    icon: Icons.auto_stories_rounded,
                    background: AppTheme.royalBlue,
                    foreground: AppTheme.white,
                    size: 46,
                    iconSize: 24,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Text(
                    'SpellStreak',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.huge),
            EntranceFade(
              delay: const Duration(milliseconds: 80),
              child: Text(
                'A little practice,\na stronger streak.',
                style: Theme.of(context).textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w700, height: 1.15),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            EntranceFade(
              delay: const Duration(milliseconds: 140),
              child: Text(
                'Build your spelling skills one word at a time.',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: colors.onSurface.withValues(alpha: 0.72),
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xxxl),
            EntranceFade(
              delay: const Duration(milliseconds: 220),
              child: const _StreakCard(),
            ),
            const SizedBox(height: AppSpacing.xxl),
            EntranceFade(
              delay: const Duration(milliseconds: 300),
              child: _DailyWordCard(
                word: word,
                onStartPractice: onStartPractice,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StreakCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return PlayfulCard(
      color: colors.primaryContainer,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Row(
        children: [
          const PlayfulIcon(
            icon: Icons.local_fire_department_rounded,
            background: AppTheme.sunnyYellow,
            foreground: AppTheme.ink,
            size: 52,
            iconSize: 30,
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Text(
              'Your streak starts today',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: colors.onPrimaryContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyWordCard extends StatelessWidget {
  const _DailyWordCard({required this.word, this.onStartPractice});

  final PracticeWord word;
  final VoidCallback? onStartPractice;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return PlayfulCard(
      color: colors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const PlayfulIcon(
                icon: Icons.menu_book_rounded,
                background: AppTheme.skyBlue,
                foreground: AppTheme.ink,
              ),
              const SizedBox(width: AppSpacing.md),
              Text(
                "TODAY'S PRACTICE",
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(letterSpacing: 1.1, fontWeight: FontWeight.w700),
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
          Text(
            word.hint,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(height: 1.5),
          ),
          const SizedBox(height: AppSpacing.xxl),
          PlayfulButton(
            label: 'Start practice',
            onPressed: onStartPractice ?? () {},
          ),
        ],
      ),
    );
  }
}
