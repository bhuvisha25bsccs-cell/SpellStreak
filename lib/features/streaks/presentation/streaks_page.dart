import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/playful_card.dart';
import '../../../core/widgets/playful_icon.dart';
import '../../auth/domain/auth_account.dart';
import '../../learning/domain/learning_progress.dart';
import '../../learning/domain/learning_repository.dart';
import '../../profile/domain/profile_repository.dart';

class StreaksPage extends StatefulWidget {
  const StreaksPage({
    super.key,
    required this.account,
    required this.learningRepository,
    required this.profileRepository,
  });

  final AuthAccount account;
  final LearningRepository learningRepository;
  final ProfileRepository profileRepository;

  @override
  State<StreaksPage> createState() => _StreaksPageState();
}

class _StreaksPageState extends State<StreaksPage> {
  LearningProgress _progress = const LearningProgress();
  List<AuthAccount> _children = [];
  AuthAccount? _selectedChild;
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
      }
    }
  }

  Future<void> _loadChild(AuthAccount child) async {
    final progress = await widget.learningRepository.loadProgress(child);
    if (!mounted) return;
    setState(() {
      _selectedChild = child;
      _progress = progress;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final current = _progress.currentStreak(now);
    final colors = Theme.of(context).colorScheme;
    return AppPage(
      title: 'Streaks',
      subtitle: 'Keep your learning fire glowing!',
      icon: Icons.local_fire_department_rounded,
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Text(_error!, style: TextStyle(color: colors.error))
          : widget.account.isGuardian && _selectedChild == null
          ? _ChildPicker(
              children: _children,
              onChoose: (child) async {
                setState(() => _loading = true);
                await _loadChild(child);
              },
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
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
                              '$current day current streak',
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(
                                    color: colors.onPrimaryContainer,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              _progress.motivation(now),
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
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        label: 'Longest streak',
                        value: '${_progress.longestStreak}',
                        icon: Icons.emoji_events_rounded,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(
                      child: _StatCard(
                        label: 'Completed days',
                        value: '${_progress.completedDates.length}',
                        icon: Icons.calendar_month_rounded,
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
                        'This week',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          for (final date in _weekDates(now))
                            _DayIndicator(
                              date: date,
                              completed: _progress.completedDates.contains(
                                _dateKey(date),
                              ),
                              now: now,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                Text(
                  'Last completed: ${_progress.lastChallengeDate ?? "None yet"}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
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

class _StatCard extends StatelessWidget {
  const _StatCard({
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
          const SizedBox(height: AppSpacing.md),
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

class _DayIndicator extends StatelessWidget {
  const _DayIndicator({
    required this.date,
    required this.completed,
    required this.now,
  });

  final DateTime date;
  final bool completed;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final today = _dateKey(now) == _dateKey(date);
    final past = date.isBefore(DateTime(now.year, now.month, now.day));
    final icon = completed
        ? Icons.check_rounded
        : past
        ? Icons.close_rounded
        : today
        ? Icons.today_rounded
        : Icons.remove_rounded;
    final color = completed
        ? AppTheme.sunnyYellow
        : past
        ? Theme.of(context).colorScheme.surfaceContainerHighest
        : AppTheme.skyBlue;
    return Column(
      children: [
        PlayfulIcon(
          icon: icon,
          background: color,
          foreground: completed ? AppTheme.ink : AppTheme.ink,
          size: 38,
          iconSize: 20,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(_weekday(date.weekday)),
      ],
    );
  }
}

List<DateTime> _weekDates(DateTime now) {
  final monday = now.subtract(Duration(days: now.weekday - 1));
  return List.generate(
    7,
    (index) => DateTime(monday.year, monday.month, monday.day + index),
  );
}

String _weekday(int weekday) =>
    const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][weekday - 1];

String _dateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
