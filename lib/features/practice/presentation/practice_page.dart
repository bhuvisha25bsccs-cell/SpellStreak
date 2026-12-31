import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/playful_button.dart';
import '../../../core/widgets/playful_card.dart';
import '../../../core/widgets/playful_icon.dart';
import '../data/repositories/local_practice_repository.dart';
import '../domain/entities/practice_word.dart';
import '../domain/repositories/practice_repository.dart';

class PracticePage extends StatefulWidget {
  const PracticePage({
    super.key,
    this.repository = const LocalPracticeRepository(),
    this.grade = 1,
  });

  final PracticeRepository repository;
  final int grade;

  @override
  State<PracticePage> createState() => _PracticePageState();
}

class _PracticePageState extends State<PracticePage> {
  final _answer = TextEditingController();
  String? _feedback;
  bool _correct = false;

  void _checkAnswer(PracticeWord word) {
    final correct = word.isSpelledAs(_answer.text);
    setState(() {
      _correct = correct;
      _feedback = correct
          ? 'Great spelling! You got it.'
          : 'Not quite. Look at the hint and try again.';
    });
  }

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final word = widget.repository.getDailyWord(grade: widget.grade);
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
              onPressed: () => _checkAnswer(word),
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
          ],
        ),
      ),
    );
  }
}
