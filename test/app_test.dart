import 'package:flutter_test/flutter_test.dart';
import 'package:spellstreak/app/app.dart';
import 'package:spellstreak/features/auth/domain/auth_account.dart';
import 'package:spellstreak/features/auth/domain/auth_service.dart';
import 'package:spellstreak/features/practice/domain/entities/practice_word.dart';

class _FakeAuthService implements AuthService {
  const _FakeAuthService({this.account});

  final AuthAccount? account;

  @override
  Future<AuthAccount?> restoreSession() async => account;

  @override
  Future<AuthAccount> register({
    required String name,
    required String email,
    required String password,
    required AuthRole role,
    String? guardianEmail,
    String? guardianPassword,
  }) async => AuthAccount(
    id: '${role.name}:$email',
    email: email,
    name: name,
    role: role,
  );

  @override
  Future<AuthAccount> login({
    required String email,
    required String password,
    required AuthRole role,
  }) async => AuthAccount(
    id: '${role.name}:$email',
    email: email,
    name: 'Test Learner',
    role: role,
  );

  @override
  Future<void> logout() async {}
}

const _testAccount = AuthAccount(
  id: 'child:test@example.com',
  email: 'test@example.com',
  name: 'Test Learner',
  role: AuthRole.child,
);

void main() {
  testWidgets('renders the SpellStreak home screen', (tester) async {
    await tester.pumpWidget(
      const SpellStreakApp(
        authService: _FakeAuthService(account: _testAccount),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('SpellStreak'), findsOneWidget);
    expect(find.text('A little practice,\na stronger streak.'), findsOneWidget);
    expect(find.text('Start practice'), findsOneWidget);
  });

  testWidgets('navigates through every main destination', (tester) async {
    await tester.pumpWidget(
      const SpellStreakApp(
        authService: _FakeAuthService(account: _testAccount),
      ),
    );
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
    await tester.pumpWidget(
      const SpellStreakApp(
        authService: _FakeAuthService(account: _testAccount),
      ),
    );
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

  testWidgets('auth page validates required fields', (tester) async {
    await tester.pumpWidget(
      const SpellStreakApp(authService: _FakeAuthService()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Create account'), findsOneWidget);
    await tester.tap(find.text('Create account'));
    await tester.pump();

    expect(find.text('Name is required.'), findsOneWidget);
    expect(find.text('Email is required.'), findsOneWidget);
    expect(find.text('Password is required.'), findsOneWidget);
  });
}
