import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/playful_card.dart';
import '../../../core/widgets/playful_icon.dart';

class GamesPage extends StatelessWidget {
  const GamesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Games',
      subtitle: 'Pick a game and play!',
      icon: Icons.extension_rounded,
      child: Column(
        children: [
          _GameCard(
            icon: Icons.shuffle_rounded,
            title: 'Word Mix-Up',
            description: 'Put the letters in the right order.',
            color: AppTheme.skyBlue,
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
  });

  final IconData icon;
  final String title;
  final String description;
  final Color color;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return PlayfulCard(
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
    );
  }
}
