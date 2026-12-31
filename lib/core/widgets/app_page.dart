import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'entrance_fade.dart';
import 'playful_icon.dart';

class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.child,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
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
                PlayfulIcon(
                  icon: icon,
                  background: AppTheme.royalBlue,
                  foreground: AppTheme.white,
                  size: 46,
                  iconSize: 24,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    title,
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
              subtitle,
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w700, height: 1.15),
            ),
          ),
          const SizedBox(height: AppSpacing.xxxl),
          EntranceFade(delay: const Duration(milliseconds: 170), child: child),
        ],
      ),
    );
  }
}
