import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/playful_button.dart';
import '../../../core/widgets/playful_card.dart';
import '../../../core/widgets/playful_icon.dart';
import '../../auth/domain/auth_account.dart';
import '../domain/competition.dart';
import '../domain/competition_repository.dart';

class DailyCompetitionPage extends StatefulWidget {
  const DailyCompetitionPage({
    super.key,
    required this.account,
    required this.repository,
    required this.grade,
  });

  final AuthAccount account;
  final CompetitionRepository repository;
  final int grade;

  @override
  State<DailyCompetitionPage> createState() => _DailyCompetitionPageState();
}

class _DailyCompetitionPageState extends State<DailyCompetitionPage> {
  final List<TextEditingController> _answers = [];
  DailyCompetition? _competition;
  CompetitionStatus? _status;
  int _question = 0;
  bool _loading = true;
  bool _saving = false;
  bool _checked = false;
  bool _correct = false;
  String? _feedback;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!widget.account.isChild) {
      setState(() => _loading = false);
      return;
    }
    final competition = await widget.repository.loadCompetition(
      child: widget.account,
      grade: widget.grade,
    );
    final status = await widget.repository.loadStatus(
      child: widget.account,
      grade: widget.grade,
    );
    if (!mounted) return;
    setState(() {
      _competition = competition;
      _status = status;
      _answers.addAll(
        List.generate(competition.words.length, (_) => TextEditingController()),
      );
      _loading = false;
    });
  }

  void _checkCurrent() {
    final competition = _competition;
    if (competition == null) return;
    final answer = _answers[_question].text;
    final correct = competition.words[_question].isSpelledAs(answer);
    setState(() {
      _checked = true;
      _correct = correct;
      _feedback = correct
          ? 'Correct!'
          : 'Not quite. The correct spelling is "${competition.words[_question].word}".';
    });
  }

  void _next() {
    final competition = _competition;
    if (competition == null) return;
    setState(() {
      _question = (_question + 1) % competition.words.length;
      _checked = false;
      _correct = false;
      _feedback = null;
    });
  }

  Future<void> _submit() async {
    final competition = _competition;
    if (_saving || competition == null || widget.account.isGuardian) return;
    if (_answers.any((controller) => controller.text.trim().isEmpty)) {
      setState(() => _feedback = 'Answer all five words before submitting.');
      return;
    }
    setState(() => _saving = true);
    try {
      final result = await widget.repository.submit(
        child: widget.account,
        grade: widget.grade,
        answers: [
          for (var index = 0; index < competition.words.length; index++)
            CompetitionAnswer(
              word: competition.words[index].word,
              answer: _answers[index].text,
            ),
        ],
      );
      if (!mounted) return;
      if (result == CompetitionSubmitResult.duplicate) {
        setState(() {
          _feedback = 'You already submitted today’s competition. Duplicate submissions are not allowed.';
          _saving = false;
        });
        return;
      }
      final status = await widget.repository.loadStatus(
        child: widget.account,
        grade: widget.grade,
      );
      setState(() {
        _status = status;
        _feedback =
            'Verified score: ${status!.verifiedScore} / 50 • Rank ${status.rank} of ${status.participantCount}.';
        _saving = false;
      });
    } on CompetitionException catch (error) {
      if (!mounted) return;
      setState(() {
        _feedback = error.message;
        _saving = false;
      });
    } on Exception {
      if (!mounted) return;
      setState(() {
        _feedback =
            'Network or server error. Check your connection and try again.';
        _saving = false;
      });
    }
  }

  @override
  void dispose() {
    for (final controller in _answers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final completed = _status?.completed ?? false;
    return AppPage(
      title: 'Daily Spelling Competition',
      subtitle: 'Five words. Verified score. One submission.',
      icon: Icons.emoji_events_rounded,
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : widget.account.isGuardian
          ? const PlayfulCard(
              child: Text(
                'Guardian accounts can view linked child progress, but cannot submit a child’s competition.',
              ),
            )
          : PlayfulCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const PlayfulIcon(
                        icon: Icons.emoji_events_rounded,
                        background: AppTheme.sunnyYellow,
                        foreground: AppTheme.ink,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          completed
                              ? 'Result: ${_status!.verifiedScore} / 50'
                              : 'Question ${_question + 1} of 5',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  if (completed)
                    Text(
                      'Rank ${_status!.rank} of ${_status!.participantCount} participants.',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    )
                  else ...[
                    Text(
                      'Hint: ${_competition!.words[_question].hint}',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    TextField(
                      controller: _answers[_question],
                      enabled: !completed,
                      autocorrect: false,
                      textCapitalization: TextCapitalization.none,
                      decoration: const InputDecoration(
                        labelText: 'Type the spelling',
                      ),
                      onSubmitted: (_) => _checkCurrent(),
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    PlayfulButton(
                      label: _checked ? 'Checked' : 'Check spelling',
                      icon: Icons.check_rounded,
                      onPressed: _checked ? () {} : _checkCurrent,
                    ),
                    if (_checked && _question < 4) ...[
                      const SizedBox(height: AppSpacing.lg),
                      OutlinedButton.icon(
                        onPressed: _next,
                        icon: const Icon(Icons.arrow_forward_rounded),
                        label: const Text('Next word'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(56),
                        ),
                      ),
                    ],
                    if (_question == 4) ...[
                      const SizedBox(height: AppSpacing.lg),
                      PlayfulButton(
                        label: _saving ? 'Verifying...' : 'Submit competition',
                        icon: Icons.emoji_events_rounded,
                        onPressed: _submit,
                      ),
                    ],
                  ],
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
