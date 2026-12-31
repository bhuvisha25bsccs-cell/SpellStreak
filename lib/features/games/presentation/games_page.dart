import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/playful_card.dart';
import '../../../core/widgets/playful_icon.dart';

class GamesPage extends StatelessWidget {
  const GamesPage({
    super.key,
    this.onListenSpell,
    this.onMissingLetters,
    this.onWordScramble,
    this.onMultipleChoiceQuiz,
    this.onDailyCompetition,
    this.onLeaderboard,
  });

  final VoidCallback? onListenSpell;
  final VoidCallback? onMissingLetters;
  final VoidCallback? onWordScramble;
  final VoidCallback? onMultipleChoiceQuiz;
  final VoidCallback? onDailyCompetition;
  final VoidCallback? onLeaderboard;

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Games',
      subtitle: 'Pick a game and play!',
      icon: Icons.extension_rounded,
      child: Column(
        children: [
          _GameCard(
            icon: Icons.hearing_rounded,
            title: 'Listen & Spell',
            description: 'Hear a word, then type the spelling.',
            color: AppTheme.skyBlue,
            onTap: onListenSpell,
          ),
          const SizedBox(height: AppSpacing.xxl),
          _GameCard(
            icon: Icons.text_fields_rounded,
            title: 'Missing Letters',
            description: 'Choose the letters that complete the word.',
            color: AppTheme.sunnyYellow,
            onTap: onMissingLetters,
          ),
          const SizedBox(height: AppSpacing.xxl),
          _GameCard(
            icon: Icons.shuffle_rounded,
            title: 'Word Scramble',
            description: 'Unscramble letters using a hint.',
            color: AppTheme.royalBlue,
            foreground: AppTheme.white,
            onTap: onWordScramble,
          ),
          const SizedBox(height: AppSpacing.xxl),
          _GameCard(
            icon: Icons.quiz_rounded,
            title: 'Multiple Choice Quiz',
            description: 'Choose the correct spelling from four options.',
            color: AppTheme.skyBlue,
            onTap: onMultipleChoiceQuiz,
          ),
          const SizedBox(height: AppSpacing.xxl),
          _GameCard(
            icon: Icons.emoji_events_rounded,
            title: 'Daily Spelling Competition',
            description: 'Five words, verified score, and daily rank.',
            color: AppTheme.sunnyYellow,
            onTap: onDailyCompetition,
          ),
          const SizedBox(height: AppSpacing.xxl),
          _GameCard(
            icon: Icons.leaderboard_rounded,
            title: 'Grade Leaderboard',
            description: 'See verified daily competition rankings.',
            color: AppTheme.royalBlue,
            foreground: AppTheme.white,
            onTap: onLeaderboard,
          ),
          const SizedBox(height: AppSpacing.xxl),
          _GameCard(
            icon: Icons.bolt_rounded,
            title: 'Quick Spell',
            description: 'Spell as many words as you can.',
            color: AppTheme.sunnyYellow,
          ),
          const SizedBox(height: AppSpacing.xxl),
          _GameCard(
            icon: Icons.emoji_events_rounded,
            title: 'Challenge Cup',
            description: 'Beat your best score.',
            color: AppTheme.royalBlue,
            foreground: AppTheme.white,
          ),
        ],
      ),
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
    this.foreground = AppTheme.ink,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final Color color;
  final Color foreground;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: '$title. $description',
      onTap: onTap,
      child: GestureDetector(
        onTap: onTap,
        child: PlayfulCard(
          child: Row(
            children: [
              PlayfulIcon(
                icon: icon,
                background: color,
                foreground: foreground,
                size: 56,
                iconSize: 30,
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      description,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}
