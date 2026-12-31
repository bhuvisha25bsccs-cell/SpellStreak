import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/playful_card.dart';
import '../../auth/domain/auth_account.dart';
import '../data/notification_service.dart';
import '../domain/notification_preference_repository.dart';
import '../domain/notification_preferences.dart';

class NotificationSettingsPage extends StatefulWidget {
  const NotificationSettingsPage({
    super.key,
    required this.guardian,
    required this.children,
    required this.repository,
  });

  final AuthAccount guardian;
  final List<AuthAccount> children;
  final NotificationPreferenceRepository repository;

  @override
  State<NotificationSettingsPage> createState() =>
      _NotificationSettingsPageState();
}

class _NotificationSettingsPageState extends State<NotificationSettingsPage> {
  String? _selectedChildId;
  NotificationPreferences _preferences = const NotificationPreferences();
  bool _loading = true;
  bool _saving = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _selectedChildId = widget.children.isEmpty
        ? null
        : widget.children.first.id;
    _load();
  }

  Future<void> _load() async {
    final childId = _selectedChildId;
    if (childId == null) {
      setState(() => _loading = false);
      return;
    }
    final preferences = await widget.repository.loadForChild(
      requester: widget.guardian,
      targetChildId: childId,
    );
    if (!mounted) return;
    setState(() {
      _preferences = preferences;
      _loading = false;
    });
  }

  Future<void> _save() async {
    final childId = _selectedChildId;
    if (childId == null || _saving) return;
    setState(() => _saving = true);
    try {
      await widget.repository.saveForChild(
        guardian: widget.guardian,
        targetChildId: childId,
        preferences: _preferences,
      );
      final all = await widget.repository.linkedPreferences(widget.guardian);
      var aggregate = const NotificationPreferences();
      for (final preferences in all.values) {
        aggregate = aggregate.copyWith(
          dailyPractice: aggregate.dailyPractice || preferences.dailyPractice,
          unfinishedChallenge:
              aggregate.unfinishedChallenge || preferences.unfinishedChallenge,
          streak: aggregate.streak || preferences.streak,
          achievement: aggregate.achievement || preferences.achievement,
        );
      }
      await NotificationService.sync(aggregate);
    } on Exception {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _message =
            'Could not save preferences. Check your connection and try again.';
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _message = 'Notification preferences saved.';
    });
  }

  Future<void> _requestPermission() async {
    final granted = await NotificationService.requestPermission();
    if (!mounted) return;
    setState(() {
      _message = granted
          ? 'Notification permission granted.'
          : 'Notification permission was not granted.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Notification settings',
      subtitle: 'Parent-controlled child reminders',
      icon: Icons.notifications_rounded,
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : widget.children.isEmpty
          ? const PlayfulCard(child: Text('No linked children yet.'))
          : PlayfulCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _selectedChildId,
                    decoration: const InputDecoration(labelText: 'Child'),
                    items: [
                      for (final child in widget.children)
                        DropdownMenuItem(
                          value: child.id,
                          child: Text(child.name),
                        ),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _selectedChildId = value;
                        _loading = true;
                      });
                      _load();
                    },
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  SwitchListTile(
                    title: const Text('Daily practice reminder'),
                    subtitle: const Text('A gentle reminder to practice.'),
                    value: _preferences.dailyPractice,
                    onChanged: (value) => setState(
                      () => _preferences = _preferences.copyWith(
                        dailyPractice: value,
                      ),
                    ),
                  ),
                  SwitchListTile(
                    title: const Text('Unfinished challenge'),
                    subtitle: const Text(
                      'A reminder when a challenge is open.',
                    ),
                    value: _preferences.unfinishedChallenge,
                    onChanged: (value) => setState(
                      () => _preferences = _preferences.copyWith(
                        unfinishedChallenge: value,
                      ),
                    ),
                  ),
                  SwitchListTile(
                    title: const Text('Streak reminder'),
                    subtitle: const Text('A reminder to keep a streak going.'),
                    value: _preferences.streak,
                    onChanged: (value) => setState(
                      () => _preferences = _preferences.copyWith(streak: value),
                    ),
                  ),
                  SwitchListTile(
                    title: const Text('Achievement notification'),
                    subtitle: const Text('A notification for a new badge.'),
                    value: _preferences.achievement,
                    onChanged: (value) => setState(
                      () => _preferences = _preferences.copyWith(
                        achievement: value,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  FilledButton.icon(
                    onPressed: _requestPermission,
                    icon: const Icon(Icons.notification_important_rounded),
                    label: const Text('Request notification permission'),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: const Icon(Icons.save_rounded),
                    label: Text(_saving ? 'Saving...' : 'Save preferences'),
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Text(_message!),
                  ],
                ],
              ),
            ),
    );
  }
}
