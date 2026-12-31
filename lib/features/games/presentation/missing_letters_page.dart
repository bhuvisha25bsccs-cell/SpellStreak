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
import '../domain/missing_letter_level.dart';

class MissingLettersPage extends StatefulWidget {
  const MissingLettersPage({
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
  State<MissingLettersPage> createState() => _MissingLettersPageState();
}

class _MissingLettersPageState extends State<MissingLettersPage> {
  final _random = Random();
  MissingLetterLevel _level = MissingLetterLevel.beginner;
  late List<PracticeWord> _words;
  late PracticeWord _word;
  late List<int> _missingIndexes;
  late List<String> _choices;
  final Map<int, String> _answers = {};
  int? _activeBlank;
  int _wordIndex = 0;
  int _score = 0;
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
    _buildPuzzle();
  }

  MissingLetterLevel _levelForGrade(int grade) {
    if (grade <= 3) return MissingLetterLevel.beginner;
    if (grade <= 7) return MissingLetterLevel.intermediate;
    return MissingLetterLevel.advanced;
  }

  void _buildPuzzle() {
    final available = List<int>.generate(_word.word.length, (index) => index);
    available.shuffle(_random);
    _missingIndexes = available.take(_level.missingCount).toList()..sort();
    final correctLetters = [
      for (final index in _missingIndexes) _word.word[index].toLowerCase(),
    ];
    final distractors = <String>{};
    const alphabet = 'abcdefghijklmnopqrstuvwxyz';
    while (distractors.length < 3) {
      final letter = alphabet[_random.nextInt(alphabet.length)];
      if (!correctLetters.contains(letter)) distractors.add(letter);
    }
    _choices = [...correctLetters, ...distractors]..shuffle(_random);
    _answers.clear();
    _activeBlank = _missingIndexes.first;
    _checked = false;
    _correct = false;
    _feedback = null;
  }

  void _chooseBlank(int index) {
    if (_checked || widget.account.isGuardian) return;
    setState(() => _activeBlank = index);
  }

  void _chooseLetter(String letter) {
    if (_checked || widget.account.isGuardian) return;
    final index = _activeBlank;
    if (index == null) {
      setState(() => _feedback = 'Choose a blank first.');
      return;
    }
    setState(() {
      _answers[index] = letter;
      _feedback = null;
      final next = _missingIndexes.where(
        (missingIndex) => !_answers.containsKey(missingIndex),
      );
      _activeBlank = next.isEmpty ? null : next.first;
    });
  }

  Future<void> _checkAnswer() async {
    if (_saving || widget.account.isGuardian) return;
    if (_answers.length != _missingIndexes.length) {
      setState(() => _feedback = 'Choose a letter for every blank.');
      return;
    }
    final correct = _missingIndexes.every(
      (index) => (_answers[index] ?? '') == _word.word[index].toLowerCase(),
    );
    setState(() {
      _saving = true;
      _checked = true;
      _correct = correct;
      _feedback = correct
          ? 'Correct! +1 star'
          : 'Not quite. The complete word is "${_word.word}".';
      if (correct) _score++;
    });
    try {
      await widget.learningRepository.savePracticeResult(
        child: widget.account,
        result: PracticeResult(
          word: _word.word,
          answer: _answers.values.join(),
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
      _buildPuzzle();
    });
  }

  void _changeLevel(MissingLetterLevel level) {
    setState(() {
      _level = level;
      _buildPuzzle();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final guardianView = widget.account.isGuardian;
    return AppPage(
      title: 'Missing Letters',
      subtitle: 'Fill every blank with the correct letter.',
      icon: Icons.text_fields_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<MissingLetterLevel>(
            segments: [
              for (final level in MissingLetterLevel.values)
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
                      icon: Icons.extension_rounded,
                      background: AppTheme.skyBlue,
                      foreground: AppTheme.ink,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        'Score $_score',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxl),
                Text(
                  _word.meaning,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: AppSpacing.xxl),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (var index = 0; index < _word.word.length; index++)
                      _missingIndexes.contains(index)
                          ? ChoiceChip(
                              label: Text(
                                _answers[index]?.toUpperCase() ?? '_',
                              ),
                              selected: _activeBlank == index,
                              onSelected: (_) => _chooseBlank(index),
                            )
                          : Text(
                              _word.word[index].toUpperCase(),
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxl),
                Text(
                  'Choose letters',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: AppSpacing.lg),
                Wrap(
                  spacing: AppSpacing.lg,
                  runSpacing: AppSpacing.lg,
                  children: [
                    for (final letter in _choices)
                      ChoiceChip(
                        label: Text(letter.toUpperCase()),
                        selected: false,
                        onSelected: (_) => _chooseLetter(letter),
                      ),
                  ],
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
