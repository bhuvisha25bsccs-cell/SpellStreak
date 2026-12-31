import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/playful_card.dart';
import '../../../core/widgets/playful_icon.dart';
import '../../auth/domain/auth_account.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key, required this.account, required this.onLogout});

  final AuthAccount account;
  final Future<void> Function() onLogout;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AppPage(
      title: 'Profile',
      subtitle: 'Your spelling adventure',
      icon: Icons.face_rounded,
      child: Column(
        children: [
          PlayfulCard(
            color: colors.primaryContainer,
            child: Row(
              children: [
                const PlayfulIcon(
                  icon: Icons.sentiment_satisfied_rounded,
                  background: AppTheme.sunnyYellow,
                  foreground: AppTheme.ink,
                  size: 72,
                  iconSize: 40,
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        account.name,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: colors.onPrimaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '${account.role.label} • Level 1',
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
          const Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.auto_awesome_rounded,
                  value: '0',
                  label: 'Words learned',
                ),
                const SizedBox(height: AppSpacing.xxl),
                FilledButton.icon(
                  onPressed: onLogout,
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Logout'),
                ),
              ),
              SizedBox(width: AppSpacing.lg),
              Expanded(
                child: _StatCard(
                  icon: Icons.star_rounded,
                  value: '0',
                  label: 'Stars earned',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return PlayfulCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          PlayfulIcon(
            icon: icon,
            background: AppTheme.skyBlue,
            foreground: AppTheme.ink,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.xs),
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
