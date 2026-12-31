import 'package:flutter/material.dart';

import '../../practice/data/repositories/local_practice_repository.dart';
import '../../practice/domain/entities/practice_word.dart';
import '../../practice/domain/repositories/practice_repository.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, this.repository = const LocalPracticeRepository()});

  final PracticeRepository repository;

  @override
  Widget build(BuildContext context) {
    final word = repository.getDailyWord();
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          children: [
            Row(
              children: [
                Icon(Icons.auto_stories_rounded,
                    color: Theme.of(context).colorScheme.primary, size: 30),
                const SizedBox(width: 10),
                Text('SpellStreak',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        )),
              ],
            ),
            const SizedBox(height: 44),
            Text('A little practice,\na stronger streak.',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                    )),
            const SizedBox(height: 12),
            Text('Build your spelling skills one word at a time.',
                style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 30),
            _StreakCard(),
            const SizedBox(height: 24),
            _DailyWordCard(word: word),
          ],
        ),
      ),
    );
  }
}

class _StreakCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Icon(Icons.local_fire_department_rounded,
                color: colors.onPrimaryContainer, size: 32),
            const SizedBox(width: 14),
            Expanded(
              child: Text('Your streak starts today',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: colors.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      )),
            ),
          ],
        ),
      ),
    );
  }
}

class _DailyWordCard extends StatelessWidget {
  const _DailyWordCard({required this.word});

  final PracticeWord word;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("TODAY'S PRACTICE",
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      letterSpacing: 1.1,
                      fontWeight: FontWeight.w700,
                    )),
            const SizedBox(height: 12),
            Text(word.word,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    )),
            const SizedBox(height: 6),
            Text(word.hint, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Start practice'),
            ),
          ],
        ),
      ),
    );
  }
}
