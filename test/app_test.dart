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

  test('checks an answer without case or surrounding whitespace sensitivity', () {
    const word = PracticeWord(word: 'bright', hint: 'Full of light or color.');

    expect(word.isSpelledAs(' Bright '), isTrue);
    expect(word.isSpelledAs('brigt'), isFalse);
  });
}
