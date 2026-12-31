import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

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

class ListenSpellPage extends StatefulWidget {
  const ListenSpellPage({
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
  State<ListenSpellPage> createState() => _ListenSpellPageState();
}

class _ListenSpellPageState extends State<ListenSpellPage> {
  final _tts = FlutterTts();
  final _answer = TextEditingController();
  late PracticeWord _word;
  int _wordIndex = 0;
  int _score = 0;
  int _round = 1;
  bool _speaking = false;
  bool _saving = false;
  String? _feedback;
  bool _correct = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _configureTts();
    _word = widget.repository.wordsForGrade(widget.grade).first;
  }

  Future<void> _configureTts() async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.42);
      await _tts.setPitch(1.0);
      await _tts.setVolume(1.0);
    } on Exception {
      if (!mounted) return;
      setState(() {
        _error = 'Pronunciation is not available on this device.';
      });
    }
    _tts.setStartHandler(() {
      if (mounted) setState(() => _speaking = true);
    });
    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _speaking = false);
    });
    _tts.setErrorHandler((message) {
      if (!mounted) return;
      setState(() {
        _speaking = false;
        _error = 'Pronunciation could not play. $message';
      });
    });
  }

  Future<void> _speak() async {
    if (_speaking) await _tts.stop();
    setState(() {
      _error = null;
      _speaking = true;
    });
    await _tts.speak(_word.word);
  }

  Future<void> _checkAnswer() async {
    if (_saving || widget.account.isGuardian) return;
    final answer = _answer.text;
    final correct = _word.isSpelledAs(answer);
    setState(() {
      _saving = true;
      _correct = correct;
      _feedback = correct
          ? 'Correct! +1 star'
          : 'Not quite. The word was "${_word.word}".';
      if (correct) _score++;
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
    final words = widget.repository.wordsForGrade(widget.grade);
    setState(() {
      _wordIndex = (_wordIndex + 1) % words.length;
      _word = words[_wordIndex];
      _round++;
      _answer.clear();
      _feedback = null;
      _correct = false;
      _error = null;
    });
  }

  @override
  void dispose() {
    _tts.stop();
    _answer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final guardianView = widget.account.isGuardian;
    return AppPage(
      title: 'Listen & Spell',
      subtitle: 'Listen carefully. Type the word.',
      icon: Icons.hearing_rounded,
      child: PlayfulCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const PlayfulIcon(
                  icon: Icons.volume_up_rounded,
                  background: AppTheme.skyBlue,
                  foreground: AppTheme.ink,
                  size: 64,
                  iconSize: 34,
                ),
                const SizedBox(width: AppSpacing.lg),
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
                        'Score $_score',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxl),
            PlayfulButton(
              label: _speaking ? 'Playing...' : 'Hear the word',
              icon: Icons.volume_up_rounded,
              onPressed: _speak,
            ),
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton.icon(
              onPressed: _speak,
              icon: const Icon(Icons.replay_rounded),
              label: const Text('Repeat pronunciation'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            TextField(
              controller: _answer,
              enabled: !guardianView,
              autocorrect: false,
              textCapitalization: TextCapitalization.none,
              decoration: const InputDecoration(
                labelText: 'Type the word you heard',
              ),
              onSubmitted: (_) => _checkAnswer(),
            ),
            const SizedBox(height: AppSpacing.xxl),
            PlayfulButton(
              label: _saving ? 'Saving...' : 'Check spelling',
              icon: Icons.check_rounded,
              onPressed: guardianView ? () {} : _checkAnswer,
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.lg),
              Text(
                _error!,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: colors.error),
              ),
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
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: _correct
                        ? colors.onSecondaryContainer
                        : colors.onTertiaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (!guardianView)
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
    );
  }
}
