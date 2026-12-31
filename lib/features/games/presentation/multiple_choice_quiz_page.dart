import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/playful_button.dart';
import '../../../core/widgets/playful_card.dart';
import '../../../core/widgets/playful_icon.dart';
import '../../auth/domain/auth_account.dart';
import '../../learning/domain/learning_repository.dart';
import '../../practice/data/repositories/local_practice_repository.dart';
import '../../practice/domain/entities/practice_result.dart';
import '../../practice/domain/entities/practice_word.dart';
import '../../practice/domain/repositories/practice_repository.dart';

class MultipleChoiceQuizPage extends StatefulWidget {
  const MultipleChoiceQuizPage({
    super.key,
    required this.account,
    required this.learningRepository,
    this.repository = const LocalPracticeRepository(),
    this.grade = 1,
  });

  final AuthAccount account;
  final LearningRepository learningRepository;
  final PracticeRepository repository;
  final int grade;

  @override
  State<MultipleChoiceQuizPage> createState() => _MultipleChoiceQuizPageState();
}

class _MultipleChoiceQuizPageState extends State<MultipleChoiceQuizPage> {
  final _random = Random();
  late List<PracticeWord> _quizWords;
  late List<String> _options;
  int _questionIndex = 0;
  int _score = 0;
  bool _answered = false;
  bool _correct = false;
  bool _saving = false;
  bool _finished = false;
  String? _selected;
  String? _feedback;

  PracticeWord get _word => _quizWords[_questionIndex];

  @override
  void initState() {
    super.initState();
    _startQuiz();
  }

  void _startQuiz() {
    final allWords = widget.repository.wordsForGrade(widget.grade);
    allWords.shuffle(_random);
    _quizWords = allWords.take(min(5, allWords.length)).toList();
    _questionIndex = 0;
    _score = 0;
    _answered = false;
    _correct = false;
    _saving = false;
    _finished = false;
    _selected = null;
    _feedback = null;
    _buildOptions();
  }

  void _buildOptions() {
    final allWords = widget.repository.wordsForGrade(widget.grade);
    final distractors =
        allWords
            .where((word) => word.word != _word.word)
            .map((word) => word.word)
            .toList()
          ..shuffle(_random);
    _options = [_word.word, ...distractors.take(3)]..shuffle(_random);
  }

  Future<void> _choose(String option) async {
    if (_answered || _saving || widget.account.isGuardian) return;
    final correct = option == _word.word;
    setState(() {
      _selected = option;
      _answered = true;
      _correct = correct;
      _saving = true;
      _feedback = correct
          ? 'Correct! +1 point'
          : 'Not quite. The correct spelling is "${_word.word}".';
      if (correct) _score++;
    });
    try {
      await widget.learningRepository.savePracticeResult(
        child: widget.account,
        result: PracticeResult(
          word: _word.word,
          answer: option,
          correct: correct,
          grade: widget.grade,
          completedAt: DateTime.now(),
        ),
      );
    } on Exception {
      if (!mounted) return;
      setState(() {
        _feedback = 'Answer checked, but the result could not be saved.';
      });
    }
    if (mounted) setState(() => _saving = false);
  }

  void _next() {
    if (_questionIndex + 1 >= _quizWords.length) {
      setState(() => _finished = true);
      return;
    }
    setState(() {
      _questionIndex++;
      _answered = false;
      _correct = false;
      _selected = null;
      _feedback = null;
      _buildOptions();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final guardianView = widget.account.isGuardian;
    return AppPage(
      title: 'Multiple Choice Quiz',
      subtitle: 'Choose the correct spelling.',
      icon: Icons.quiz_rounded,
      child: _finished
          ? PlayfulCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const PlayfulIcon(
                    icon: Icons.emoji_events_rounded,
                    background: AppTheme.sunnyYellow,
                    foreground: AppTheme.ink,
                    size: 64,
                    iconSize: 36,
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  Text(
                    'Quiz complete!',
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Your score: $_score / ${_quizWords.length}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  PlayfulButton(
                    label: 'Play another quiz',
                    icon: Icons.replay_rounded,
                    onPressed: () => setState(_startQuiz),
                  ),
                ],
              ),
            )
          : PlayfulCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const PlayfulIcon(
                        icon: Icons.help_rounded,
                        background: AppTheme.skyBlue,
                        foreground: AppTheme.ink,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          'Question ${_questionIndex + 1} of ${_quizWords.length}',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        'Score $_score',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  Text(
                    'Which spelling is correct?',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Hint: ${_word.hint}',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  for (final option in _options)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                      child: OutlinedButton(
                        onPressed: guardianView ? null : () => _choose(option),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(56),
                          backgroundColor: _selected == option
                              ? (_correct
                                    ? colors.secondaryContainer
                                    : colors.tertiaryContainer)
                              : null,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        child: Text(option),
                      ),
                    ),
                  if (_feedback != null) ...[
                    const SizedBox(height: AppSpacing.lg),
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
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Explanation: ${_word.meaning} Example: ${_word.exampleSentence}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    if (!guardianView)
                      PlayfulButton(
                        label: _questionIndex + 1 == _quizWords.length
                            ? 'See final score'
                            : 'Next question',
                        icon: Icons.arrow_forward_rounded,
                        onPressed: _next,
                      ),
                  ],
                  if (guardianView) ...[
                    const SizedBox(height: AppSpacing.xxl),
                    Text(
                      'Guardian accounts can view linked child progress, but cannot submit quiz answers.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
