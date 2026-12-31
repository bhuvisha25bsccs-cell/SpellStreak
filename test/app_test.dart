import 'package:flutter_test/flutter_test.dart';
import 'package:spellstreak/app/app.dart';
import 'package:spellstreak/features/practice/domain/entities/practice_word.dart';

void main() {
  testWidgets('renders the SpellStreak home screen', (tester) async {
    await tester.pumpWidget(const SpellStreakApp());

    expect(find.text('SpellStreak'), findsOneWidget);
    expect(find.text('A little practice,\na stronger streak.'), findsOneWidget);
    expect(find.text('Start practice'), findsOneWidget);
  });

  testWidgets('navigates through every main destination', (tester) async {
    await tester.pumpWidget(const SpellStreakApp());
    await tester.pumpAndSettle();

    for (final destination in [
      ('Practice', 'Can you spell this word?'),
      ('Games', 'Pick a game and play!'),
      ('Streaks', 'Keep your learning fire glowing!'),
      ('Profile', 'Your spelling adventure'),
      ('Home', 'A little practice,\na stronger streak.'),
    ]) {
      await tester.tap(find.text(destination.$1).last);
      await tester.pumpAndSettle();
      expect(find.text(destination.$2), findsOneWidget);
    }
  });

  testWidgets('start practice jumps to the practice tab', (tester) async {
    await tester.pumpWidget(const SpellStreakApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start practice'));
    await tester.pumpAndSettle();

    expect(find.text('Can you spell this word?'), findsOneWidget);
  });

  test(
    'checks an answer without case or surrounding whitespace sensitivity',
    () {
      const word = PracticeWord(
        word: 'bright',
        hint: 'Full of light or color.',
      );

      expect(word.isSpelledAs(' Bright '), isTrue);
      expect(word.isSpelledAs('brigt'), isFalse);
    },
  );
}
