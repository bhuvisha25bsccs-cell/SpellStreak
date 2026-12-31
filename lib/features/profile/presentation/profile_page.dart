import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/playful_card.dart';
import '../../../core/widgets/playful_icon.dart';
import '../../auth/domain/auth_account.dart';
import '../../learning/domain/learning_repository.dart';
import '../../learning/domain/learning_progress.dart';
import '../../learning/domain/reward.dart';
import '../../notifications/domain/notification_preference_repository.dart';
import '../../notifications/presentation/notification_settings_page.dart';
import '../domain/child_profile.dart';
import '../domain/profile_repository.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.account,
    required this.onLogout,
    required this.repository,
    required this.learningRepository,
    required this.notificationRepository,
    this.onParentDashboard,
  });

  final AuthAccount account;
  final Future<void> Function() onLogout;
  final ProfileRepository repository;
  final LearningRepository learningRepository;
  final NotificationPreferenceRepository notificationRepository;
  final VoidCallback? onParentDashboard;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  ChildProfile? _ownProfile;
  List<AuthAccount> _linkedChildren = [];
  bool _loading = true;
  String? _error;
  List<RewardStatus> _rewards = [];
  LearningProgress _progress = const LearningProgress();
  String? _rewardMessage;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      if (widget.account.isChild) {
        final profile = await widget.repository.loadProfile(
          requester: widget.account,
          targetAccountId: widget.account.id,
        );
        if (!mounted) return;
        setState(() {
          _ownProfile = profile;
          _loading = false;
        });
        final rewards = await widget.learningRepository.loadRewards(
          widget.account,
        );
        final progress = await widget.learningRepository.loadProgress(
          widget.account,
        );
        if (!mounted) return;
        setState(() {
          _rewards = rewards;
          _progress = progress;
        });
      } else {
        final children = await widget.repository.linkedChildren(widget.account);
        if (!mounted) return;
        setState(() {
          _linkedChildren = children;
          _loading = false;
        });
      }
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
            'Could not load profile data. Check your connection and try again.';
        _loading = false;
      });
    }
  }

  Future<void> _save(ChildProfile profile) async {
    await widget.repository.saveProfile(
      requester: widget.account,
      profile: profile,
    );
    if (!mounted) return;
    setState(() {
      if (widget.account.isChild) _ownProfile = profile;
    });
  }

  Future<void> _manageChild(AuthAccount child) async {
    final profile = await widget.repository.loadProfile(
      requester: widget.account,
      targetAccountId: child.id,
    );
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: _ProfileEditor(
              profile: profile,
              onSave: (updated) async {
                await _save(updated);
                if (mounted) Navigator.pop(context);
              },
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AppPage(
      title: 'Profile',
      subtitle: widget.account.isChild
          ? 'Your spelling adventure'
          : 'Manage linked learner profiles',
      icon: Icons.face_rounded,
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Text(_error!, style: TextStyle(color: colors.error))
          : widget.account.isChild
          ? _ChildProfileContent(
              account: widget.account,
              profile: _ownProfile!,
              onSave: _save,
              onLogout: widget.onLogout,
              rewards: _rewards,
              progress: _progress,
              rewardMessage: _rewardMessage,
              onClaim: _claimReward,
            )
          : _GuardianProfileContent(
              account: widget.account,
              children: _linkedChildren,
              onManage: _manageChild,
              onLogout: widget.onLogout,
              onParentDashboard: widget.onParentDashboard,
              notificationRepository: widget.notificationRepository,
            ),
    );
  }

  Future<void> _claimReward(String rewardId) async {
    final claimed = await widget.learningRepository.claimReward(
      child: widget.account,
      rewardId: rewardId,
    );
    if (!mounted) return;
    if (claimed) {
      final rewards = await widget.learningRepository.loadRewards(
        widget.account,
      );
      if (mounted) {
        setState(() {
          _rewards = rewards;
          _rewardMessage = 'Reward claimed!';
        });
      }
    } else if (mounted) {
      setState(
        () => _rewardMessage = 'This reward is locked or already claimed.',
      );
    }
  }
}

class _ChildProfileContent extends StatelessWidget {
  const _ChildProfileContent({
    required this.account,
    required this.profile,
    required this.onSave,
    required this.onLogout,
    required this.rewards,
    required this.progress,
    required this.rewardMessage,
    required this.onClaim,
  });

  final AuthAccount account;
  final ChildProfile profile;
  final Future<void> Function(ChildProfile) onSave;
  final Future<void> Function() onLogout;
  final List<RewardStatus> rewards;
  final LearningProgress progress;
  final String? rewardMessage;
  final Future<void> Function(String) onClaim;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ProfileHeader(
          name: profile.name,
          avatar: profile.avatar,
          subtitle: '${account.role.label} • Grade ${profile.grade}',
        ),
        const SizedBox(height: AppSpacing.xxl),
        _ProfileEditor(profile: profile, onSave: onSave),
        const SizedBox(height: AppSpacing.xxl),
        Row(
          children: [
            Expanded(
              child: _SummaryCard(
                icon: Icons.star_rounded,
                value: '${progress.stars}',
                label: 'Stars',
              ),
            ),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: _SummaryCard(
                icon: Icons.auto_awesome_rounded,
                value: '${progress.points}',
                label: 'Points',
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxl),
        Text(
          'Achievements',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.lg),
        for (final status in rewards) ...[
          PlayfulCard(
            child: ListTile(
              leading: PlayfulIcon(
                icon: _rewardIcon(status.reward.icon),
                background: status.unlocked
                    ? AppTheme.sunnyYellow
                    : Theme.of(context).colorScheme.surfaceContainerHighest,
                foreground: AppTheme.ink,
              ),
              title: Text(status.reward.title),
              subtitle: Text(
                status.unlocked
                    ? status.claimed
                          ? 'Claimed'
                          : status.reward.description
                    : 'Locked • ${status.reward.description}',
              ),
              trailing: status.unlocked && !status.claimed
                  ? TextButton(
                      onPressed: () => onClaim(status.reward.id),
                      child: const Text('Claim'),
                    )
                  : Icon(
                      status.claimed
                          ? Icons.check_circle_rounded
                          : Icons.lock_rounded,
                    ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (rewardMessage != null) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(
            rewardMessage!,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
        const SizedBox(height: AppSpacing.xxl),
        FilledButton.icon(
          onPressed: onLogout,
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Logout'),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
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
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          PlayfulIcon(
            icon: icon,
            background: AppTheme.sunnyYellow,
            foreground: AppTheme.ink,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          Text(label),
        ],
      ),
    );
  }
}

IconData _rewardIcon(String icon) => switch (icon) {
  'book' => Icons.menu_book_rounded,
  'points' => Icons.auto_awesome_rounded,
  'fire' => Icons.local_fire_department_rounded,
  'calendar' => Icons.calendar_month_rounded,
  'trophy' => Icons.emoji_events_rounded,
  _ => Icons.star_rounded,
};

class _GuardianProfileContent extends StatelessWidget {
  const _GuardianProfileContent({
    required this.account,
    required this.children,
    required this.onManage,
    required this.onLogout,
    required this.onParentDashboard,
    required this.notificationRepository,
  });

  final AuthAccount account;
  final List<AuthAccount> children;
  final Future<void> Function(AuthAccount) onManage;
  final Future<void> Function() onLogout;
  final VoidCallback? onParentDashboard;
  final NotificationPreferenceRepository notificationRepository;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ProfileHeader(
          name: account.name,
          avatar: 'guardian',
          subtitle: account.role.label,
        ),
        const SizedBox(height: AppSpacing.xxl),
        if (onParentDashboard != null)
          PlayfulCard(
            child: ListTile(
              leading: const PlayfulIcon(
                icon: Icons.dashboard_rounded,
                background: AppTheme.sunnyYellow,
                foreground: AppTheme.ink,
              ),
              title: const Text('Parent dashboard'),
              subtitle: const Text(
                'Accuracy, practice time, challenge and learning reports.',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: onParentDashboard,
            ),
          ),
        if (onParentDashboard != null) const SizedBox(height: AppSpacing.xxl),
        Text(
          'Linked child profiles',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (children.isEmpty)
          const PlayfulCard(
            child: Text(
              'No linked child accounts yet. A child can register using your guardian email and password.',
            ),
          )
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
                subtitle: Text(child.email),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => onManage(child),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        const SizedBox(height: AppSpacing.xxl),
        PlayfulCard(
          child: ListTile(
            leading: const PlayfulIcon(
              icon: Icons.notifications_rounded,
              background: AppTheme.skyBlue,
              foreground: AppTheme.ink,
            ),
            title: const Text('Notification settings'),
            subtitle: const Text(
              'Parent-controlled reminders for linked children.',
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () async {
              await showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => NotificationSettingsPage(
                  guardian: account,
                  children: children,
                  repository: notificationRepository,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        FilledButton.icon(
          onPressed: onLogout,
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Logout'),
        ),
      ],
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.name,
    required this.avatar,
    required this.subtitle,
  });

  final String name;
  final String avatar;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return PlayfulCard(
      color: colors.primaryContainer,
      child: Row(
        children: [
          PlayfulIcon(
            icon: _avatarIcon(avatar),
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
                  name,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: colors.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: colors.onPrimaryContainer),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileEditor extends StatefulWidget {
  const _ProfileEditor({required this.profile, required this.onSave});

  final ChildProfile profile;
  final Future<void> Function(ChildProfile) onSave;

  @override
  State<_ProfileEditor> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends State<_ProfileEditor> {
  late final TextEditingController _name;
  late final TextEditingController _details;
  late String _avatar;
  late int _grade;
  late LearningFocus _focus;
  late LearningDifficulty _difficulty;
  late int _dailyGoal;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.profile.name);
    _details = TextEditingController(text: widget.profile.details);
    _avatar = widget.profile.avatar;
    _grade = widget.profile.grade;
    _focus = widget.profile.focus;
    _difficulty = widget.profile.difficulty;
    _dailyGoal = widget.profile.dailyGoal;
  }

  @override
  void dispose() {
    _name.dispose();
    _details.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) return;
    setState(() => _saving = true);
    await widget.onSave(
      widget.profile.copyWith(
        name: _name.text.trim(),
        avatar: _avatar,
        details: _details.text.trim(),
        grade: _grade,
        focus: _focus,
        difficulty: _difficulty,
        dailyGoal: _dailyGoal,
      ),
    );
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    return PlayfulCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Child profile',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.xxl),
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Child name'),
          ),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            controller: _details,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Details',
              hintText: 'Interests, learning notes...',
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          Text(
            'Avatar',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.lg,
            children: [
              for (final avatar in ['smile', 'star', 'rocket', 'book'])
                ChoiceChip(
                  label: Icon(_avatarIcon(avatar)),
                  selected: _avatar == avatar,
                  onSelected: (_) => setState(() => _avatar = avatar),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxl),
          DropdownButtonFormField<int>(
            initialValue: _grade,
            decoration: const InputDecoration(labelText: 'Grade'),
            items: [
              for (var grade = 1; grade <= 10; grade++)
                DropdownMenuItem(value: grade, child: Text('Grade $grade')),
            ],
            onChanged: (value) => setState(() => _grade = value ?? 1),
          ),
          const SizedBox(height: AppSpacing.lg),
          DropdownButtonFormField<LearningFocus>(
            initialValue: _focus,
            decoration: const InputDecoration(labelText: 'Learning focus'),
            items: [
              for (final focus in LearningFocus.values)
                DropdownMenuItem(value: focus, child: Text(_focusLabel(focus))),
            ],
            onChanged: (value) =>
                setState(() => _focus = value ?? LearningFocus.mixed),
          ),
          const SizedBox(height: AppSpacing.lg),
          DropdownButtonFormField<LearningDifficulty>(
            initialValue: _difficulty,
            decoration: const InputDecoration(labelText: 'Difficulty'),
            items: [
              for (final difficulty in LearningDifficulty.values)
                DropdownMenuItem(
                  value: difficulty,
                  child: Text(_difficultyLabel(difficulty)),
                ),
            ],
            onChanged: (value) =>
                setState(() => _difficulty = value ?? LearningDifficulty.easy),
          ),
          const SizedBox(height: AppSpacing.lg),
          DropdownButtonFormField<int>(
            initialValue: _dailyGoal,
            decoration: const InputDecoration(labelText: 'Daily word goal'),
            items: [
              for (final goal in [5, 10, 15, 20])
                DropdownMenuItem(value: goal, child: Text('$goal words')),
            ],
            onChanged: (value) => setState(() => _dailyGoal = value ?? 5),
          ),
          const SizedBox(height: AppSpacing.xxl),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.save_rounded),
            label: Text(_saving ? 'Saving...' : 'Save profile'),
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
  'guardian' => Icons.supervisor_account_rounded,
  _ => Icons.sentiment_satisfied_rounded,
};

String _focusLabel(LearningFocus focus) => switch (focus) {
  LearningFocus.mixed => 'Mixed practice',
  LearningFocus.phonics => 'Phonics',
  LearningFocus.vocabulary => 'Vocabulary',
  LearningFocus.spelling => 'Spelling',
};

String _difficultyLabel(LearningDifficulty difficulty) => switch (difficulty) {
  LearningDifficulty.easy => 'Easy',
  LearningDifficulty.medium => 'Medium',
  LearningDifficulty.challenge => 'Challenge',
};
