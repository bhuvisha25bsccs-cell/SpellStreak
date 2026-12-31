import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/playful_card.dart';
import '../../../core/widgets/playful_icon.dart';

class StreaksPage extends StatelessWidget {
  const StreaksPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AppPage(
      title: 'Streaks',
      subtitle: 'Keep your learning fire glowing!',
      icon: Icons.local_fire_department_rounded,
      child: Column(
        children: [
          PlayfulCard(
            color: colors.primaryContainer,
            child: Row(
              children: [
                const PlayfulIcon(
                  icon: Icons.local_fire_department_rounded,
                  background: AppTheme.sunnyYellow,
                  foreground: AppTheme.ink,
                  size: 64,
                  iconSize: 36,
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '0 day streak',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              color: colors.onPrimaryContainer,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Complete practice today to start.',
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: colors.onPrimaryContainer),
                      ),
                    ],
                  ),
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
                  'This week',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: AppSpacing.xxl),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final day in ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
                      Column(
                        children: [
                          PlayfulIcon(
                            icon: Icons.check_rounded,
                            background: colors.surfaceContainerHighest,
                            foreground: colors.outline,
                            size: 38,
                            iconSize: 20,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(day),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
