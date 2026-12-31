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
import '../domain/scramble_level.dart';

class WordScramblePage extends StatefulWidget {
  const WordScramblePage({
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
  State<WordScramblePage> createState() => _WordScramblePageState();
}

class _WordScramblePageState extends State<WordScramblePage> {
  final _random = Random();
  final _answer = TextEditingController();
  late List<PracticeWord> _words;
  late PracticeWord _word;
  late List<String> _scrambledLetters;
  ScrambleLevel _level = ScrambleLevel.beginner;
  int _wordIndex = 0;
  int _score = 0;
  int _round = 1;
  bool _saving = false;
  bool _checked = false;
  bool _correct = false;
  String? _feedback;

  @override
  void initState() {
    super.initState();
    _words = widget.repository.wordsForGrade(widget.grade);
    _word = _words.first;
    _level = _levelForGrade(widget.grade);
    _scramble();
  }

  ScrambleLevel _levelForGrade(int grade) {
    if (grade <= 3) return ScrambleLevel.beginner;
    if (grade <= 7) return ScrambleLevel.intermediate;
    return ScrambleLevel.advanced;
  }

  void _scramble() {
    final letters = _word.word.toLowerCase().split('');
    for (var pass = 0; pass < _level.shufflePasses; pass++) {
      letters.shuffle(_random);
    }
    if (letters.join() == _word.word.toLowerCase() && letters.length > 1) {
      final first = letters.removeAt(0);
      letters.add(first);
    }
    _scrambledLetters = letters;
  }

  Future<void> _checkAnswer() async {
    if (_saving || widget.account.isGuardian) return;
    final answer = _answer.text;
    if (answer.trim().isEmpty) {
      setState(() => _feedback = 'Type your unscrambled word first.');
      return;
    }
    final correct = _word.isSpelledAs(answer);
    setState(() {
      _saving = true;
      _checked = true;
      _correct = correct;
      _feedback = correct
          ? 'Correct! +${_level.points} ${_level.points == 1 ? 'point' : 'points'}'
          : 'Not quite. The word was "${_word.word}".';
      if (correct) _score += _level.points;
    });
    try {
      await widget.learningRepository.savePracticeResult(
        child: widget.account,
        result: PracticeResult(
          word: _word.word,
          answer: answer,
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

  void _nextWord() {
    setState(() {
      _wordIndex = (_wordIndex + 1) % _words.length;
      _word = _words[_wordIndex];
      _round++;
      _answer.clear();
      _checked = false;
      _correct = false;
      _feedback = null;
      _scramble();
    });
  }

  void _changeLevel(ScrambleLevel level) {
    setState(() {
      _level = level;
      _answer.clear();
      _checked = false;
      _correct = false;
      _feedback = null;
      _scramble();
    });
  }

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final guardianView = widget.account.isGuardian;
    return AppPage(
      title: 'Word Scramble',
      subtitle: 'Unscramble the letters to spell the word.',
      icon: Icons.shuffle_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<ScrambleLevel>(
            segments: [
              for (final level in ScrambleLevel.values)
                ButtonSegment(value: level, label: Text(level.label)),
            ],
            selected: {_level},
            onSelectionChanged: (selection) => _changeLevel(selection.first),
          ),
          const SizedBox(height: AppSpacing.xxl),
          PlayfulCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const PlayfulIcon(
                      icon: Icons.auto_awesome_rounded,
                      background: AppTheme.sunnyYellow,
                      foreground: AppTheme.ink,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Round $_round',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            'Score $_score • ${_level.points} points per correct word',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxl),
                Text(
                  'Hint: ${_word.hint}',
                  style: Theme.of(context).textTheme.bodyLarge
                      ?.copyWith(height: 1.45),
                ),
                const SizedBox(height: AppSpacing.xxl),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.md,
                  children: [
                    for (final letter in _scrambledLetters)
                      Container(
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppTheme.skyBlue,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          letter.toUpperCase(),
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: AppTheme.ink,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxl),
                TextField(
                  controller: _answer,
                  enabled: !guardianView,
                  autocorrect: false,
                  textCapitalization: TextCapitalization.none,
                  decoration: const InputDecoration(
                    labelText: 'Type the unscrambled word',
                  ),
                  onSubmitted: (_) => _checkAnswer(),
                ),
                const SizedBox(height: AppSpacing.xxl),
                PlayfulButton(
                  label: _saving ? 'Saving...' : 'Check answer',
                  icon: Icons.check_rounded,
                  onPressed: guardianView ? () {} : _checkAnswer,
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
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: _correct
                            ? colors.onSecondaryContainer
                            : colors.onTertiaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                if (_checked && !guardianView) ...[
                  const SizedBox(height: AppSpacing.lg),
                  OutlinedButton.icon(
                    onPressed: _nextWord,
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: const Text('Next word'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(56),
                    ),
                  ),
                ],
                if (guardianView) ...[
                  const SizedBox(height: AppSpacing.xxl),
                  Text(
                    'Guardian accounts can view linked child progress, but cannot submit game answers.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
