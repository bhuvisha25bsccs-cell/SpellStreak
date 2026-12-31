import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/playful_button.dart';
import '../../../core/widgets/playful_card.dart';
import '../../../core/widgets/playful_icon.dart';
import '../../auth/domain/auth_account.dart';
import '../../learning/domain/learning_progress.dart';
import '../../learning/domain/learning_repository.dart';
import '../data/repositories/local_practice_repository.dart';
import '../domain/entities/practice_word.dart';
import '../domain/entities/practice_result.dart';
import '../domain/repositories/practice_repository.dart';

class PracticePage extends StatefulWidget {
  const PracticePage({
    super.key,
    this.repository = const LocalPracticeRepository(),
    this.grade = 1,
    this.account,
    this.learningRepository,
  });

  final PracticeRepository repository;
  final int grade;
  final AuthAccount? account;
  final LearningRepository? learningRepository;

  @override
  State<PracticePage> createState() => _PracticePageState();
}

class _PracticePageState extends State<PracticePage> {
  final _session = Stopwatch();
  final _answer = TextEditingController();
  String? _feedback;
  bool _correct = false;
  bool _saving = false;
  LearningProgress _progress = const LearningProgress();

  @override
  void initState() {
    super.initState();
    _session.start();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final account = widget.account;
    final repository = widget.learningRepository;
    if (account == null || !account.isChild || repository == null) return;
    final progress = await repository.loadProgress(account);
    if (!mounted) return;
    setState(() => _progress = progress);
  }

  Future<void> _checkAnswer(PracticeWord word) async {
    if (_saving) return;
    final answer = _answer.text;
    final correct = word.isSpelledAs(_answer.text);
    setState(() {
      _correct = correct;
      _saving = true;
      _feedback = correct
          ? 'Great spelling! You got it.'
          : 'Not quite. The correct spelling is "${word.word}".';
    });
    final account = widget.account;
    final repository = widget.learningRepository;
    if (account != null && account.isChild && repository != null) {
      try {
        await repository.savePracticeResult(
          child: account,
          result: PracticeResult(
            word: word.word,
            answer: answer,
            correct: correct,
            grade: widget.grade,
            completedAt: DateTime.now(),
            durationSeconds: _session.elapsed.inSeconds == 0
                ? 1
                : _session.elapsed.inSeconds,
          ),
        );
        final progress = await repository.loadProgress(account);
        if (!mounted) return;
        setState(() => _progress = progress);
      } on Exception {
        if (!mounted) return;
        setState(() {
          _feedback =
              'The answer was checked, but the result could not be saved.';
          _saving = false;
        });
        return;
      }
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  void dispose() {
    _session.stop();
    _answer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final word = widget.repository.getDailyWord(grade: widget.grade);
    final account = widget.account;
    final guardianView = account != null && account.isGuardian;
    final colors = Theme.of(context).colorScheme;
    return AppPage(
      title: 'Practice',
      subtitle: 'Can you spell this word?',
      icon: Icons.menu_book_rounded,
      child: PlayfulCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const PlayfulIcon(
                  icon: Icons.lightbulb_rounded,
                  background: AppTheme.sunnyYellow,
                  foreground: AppTheme.ink,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    word.meaning,
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(height: 1.45),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Example: ${word.exampleSentence}',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              '${word.category} • ${word.difficulty.name}',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: AppSpacing.xxl),
            TextField(
              controller: _answer,
              enabled: !guardianView,
              autocorrect: false,
              textCapitalization: TextCapitalization.none,
              decoration: const InputDecoration(
                labelText: 'Type your answer',
                hintText: 'Spell the word',
              ),
              onSubmitted: (_) => _checkAnswer(word),
            ),
            const SizedBox(height: AppSpacing.xxl),
            PlayfulButton(
              label: 'Check answer',
              icon: Icons.check_rounded,
              onPressed: guardianView ? () {} : () => _checkAnswer(word),
            ),
            if (guardianView)
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: colors.tertiaryContainer,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Text(
                  'Guardian accounts can view linked child progress, but cannot submit child practice answers.',
                ),
              )
            else if (_feedback != null) ...[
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
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: _correct
                        ? colors.onSecondaryContainer
                        : colors.onTertiaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
            if (_progress.difficultWords.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xxl),
              Text(
                'Difficult words for extra learning',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final difficultWord in _progress.difficultWords)
                    Chip(label: Text(difficultWord)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
