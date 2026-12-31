import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/playful_button.dart';
import '../../../core/widgets/playful_card.dart';
import '../../../core/widgets/playful_icon.dart';
import '../../auth/domain/auth_account.dart';
import '../../notifications/data/notification_service.dart';
import '../../practice/domain/entities/practice_result.dart';
import '../domain/daily_challenge.dart';
import '../domain/daily_challenge_repository.dart';

class DailyChallengePage extends StatefulWidget {
  const DailyChallengePage({
    super.key,
    required this.account,
    required this.repository,
    required this.grade,
  });

  final AuthAccount account;
  final DailyChallengeRepository repository;
  final int grade;

  @override
  State<DailyChallengePage> createState() => _DailyChallengePageState();
}

class _DailyChallengePageState extends State<DailyChallengePage> {
  final _session = Stopwatch();
  final _answer = TextEditingController();
  DailyChallenge? _challenge;
  DailyChallengeStatus? _status;
  bool _loading = true;
  bool _saving = false;
  bool _correct = false;
  String? _feedback;

  @override
  void initState() {
    super.initState();
    _session.start();
    _load();
  }

  Future<void> _load() async {
    if (!widget.account.isChild) {
      setState(() => _loading = false);
      return;
    }
    final challenge = await widget.repository.loadChallenge(
      child: widget.account,
      grade: widget.grade,
    );
    final status = await widget.repository.loadStatus(widget.account);
    if (!mounted) return;
    setState(() {
      _challenge = challenge;
      _status = status;
      _loading = false;
    });
    await NotificationService.setUnfinishedChallenge(
      status == null || !status.completed,
    );
  }

  Future<void> _submit() async {
    if (_saving || _challenge == null || widget.account.isGuardian) return;
    final answer = _answer.text;
    if (answer.trim().isEmpty) {
      setState(() => _feedback = 'Type your answer first.');
      return;
    }
    setState(() => _saving = true);
    final result = PracticeResult(
      word: _challenge!.word.word,
      answer: answer,
      correct: _challenge!.word.isSpelledAs(answer),
      grade: widget.grade,
      completedAt: DateTime.now(),
      durationSeconds: _session.elapsed.inSeconds == 0
          ? 1
          : _session.elapsed.inSeconds,
    );
    try {
      final saveResult = await widget.repository.submit(
        child: widget.account,
        result: result,
        grade: widget.grade,
      );
      if (!mounted) return;
      setState(() {
        _correct = saveResult == DailyChallengeSaveResult.correct;
        _feedback = switch (saveResult) {
          DailyChallengeSaveResult.correct =>
            'Daily challenge complete! +5 points.',
          DailyChallengeSaveResult.incorrect =>
            'Not quite. Try again; the challenge is still open.',
          DailyChallengeSaveResult.duplicate =>
            'You already completed today’s challenge. Come back tomorrow!',
        };
        _saving = false;
      });
      if (saveResult == DailyChallengeSaveResult.correct) {
        await NotificationService.setUnfinishedChallenge(false);
        final status = await widget.repository.loadStatus(widget.account);
        if (mounted) setState(() => _status = status);
      }
      if (saveResult == DailyChallengeSaveResult.incorrect) {
        await NotificationService.setUnfinishedChallenge(true);
      }
    } on Exception {
      if (!mounted) return;
      setState(() {
        _feedback = 'The answer was checked, but it could not be saved.';
        _saving = false;
      });
      return;
    }
  }

  @override
  void dispose() {
    _session.stop();
    _answer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final completedToday =
        _status != null &&
        _status!.date == _challenge?.date &&
        _status!.completed;
    return AppPage(
      title: 'Daily Challenge',
      subtitle: 'A fresh spelling challenge every day.',
      icon: Icons.today_rounded,
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : widget.account.isGuardian
          ? const PlayfulCard(
              child: Text(
                'Guardian accounts can view linked child progress, but cannot submit a child’s daily challenge.',
              ),
            )
          : PlayfulCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const PlayfulIcon(
                        icon: Icons.local_fire_department_rounded,
                        background: AppTheme.sunnyYellow,
                        foreground: AppTheme.ink,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          completedToday
                              ? '${_status!.streak} day streak'
                              : 'Start today’s streak',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  Text(
                    _challenge!.word.meaning,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Example: ${_challenge!.word.exampleSentence}',
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(fontStyle: FontStyle.italic),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  TextField(
                    controller: _answer,
                    enabled: !completedToday,
                    autocorrect: false,
                    textCapitalization: TextCapitalization.none,
                    decoration: const InputDecoration(
                      labelText: 'Type today’s word',
                    ),
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  PlayfulButton(
                    label: completedToday
                        ? 'Completed today'
                        : (_saving ? 'Saving...' : 'Submit answer'),
                    icon: completedToday
                        ? Icons.check_circle_rounded
                        : Icons.check_rounded,
                    onPressed: completedToday
                        ? () => setState(
                            () => _feedback = 'You already completed today’s challenge. Come back tomorrow!',
                          )
                        : _submit,
                  ),
                  if (_feedback != null) ...[
                    const SizedBox(height: AppSpacing.xxl),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: _correct
                            ? colors.secondaryContainer
                            : colors.tertiaryContainer,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        _feedback!,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: _correct
                                  ? colors.onSecondaryContainer
                                  : colors.onTertiaryContainer,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
