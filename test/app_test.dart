import 'package:flutter_test/flutter_test.dart';
import 'package:spellstreak/app/app.dart';
import 'package:spellstreak/features/auth/domain/auth_account.dart';
import 'package:spellstreak/features/auth/domain/auth_service.dart';
import 'package:spellstreak/features/practice/domain/entities/practice_word.dart';
import 'package:spellstreak/features/practice/data/word_database.dart';
import 'package:spellstreak/features/practice/domain/word_database_validator.dart';
import 'package:spellstreak/features/learning/domain/learning_progress.dart';
import 'package:spellstreak/features/learning/domain/learning_repository.dart';
import 'package:spellstreak/features/practice/domain/entities/practice_result.dart';
import 'package:spellstreak/features/profile/domain/child_profile.dart';
import 'package:spellstreak/features/profile/domain/profile_repository.dart';
import 'package:spellstreak/features/challenge/domain/daily_challenge.dart';
import 'package:spellstreak/features/challenge/domain/daily_challenge_repository.dart';
import 'package:spellstreak/features/notifications/domain/notification_preference_repository.dart';
import 'package:spellstreak/features/notifications/domain/notification_preferences.dart';
import 'package:spellstreak/features/learning/domain/reward.dart';
import 'package:spellstreak/features/progress/domain/progress_snapshot.dart';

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

  @override
  Future<List<AuthAccount>> linkedChildren(String guardianId) async => [];
}

class _FakeProfileRepository implements ProfileRepository {
  const _FakeProfileRepository();

  @override
  Future<List<AuthAccount>> linkedChildren(AuthAccount guardian) async => [];

  @override
  Future<ChildProfile> loadProfile({
    required AuthAccount requester,
    required String targetAccountId,
  }) async => ChildProfile(
    accountId: targetAccountId,
    name: requester.name,
    avatar: 'smile',
    details: '',
    grade: 1,
    focus: LearningFocus.mixed,
    difficulty: LearningDifficulty.easy,
    dailyGoal: 5,
  );

  @override
  Future<void> saveProfile({
    required AuthAccount requester,
    required ChildProfile profile,
  }) async {}
}

class _FakeLearningRepository implements LearningRepository {
  const _FakeLearningRepository();

  @override
  Future<LearningProgress> loadProgress(AuthAccount child) async =>
      const LearningProgress(
        streak: 3,
        stars: 12,
        wordsLearned: 18,
        dailyCompleted: 3,
        achievements: ['First word', '3 day streak'],
      );

  @override
  Future<List<PracticeResult>> loadResults(AuthAccount child) async => [];

  @override
  Future<void> savePracticeResult({
    required AuthAccount child,
    required PracticeResult result,
  }) async {}

  @override
  Future<void> saveDailyChallengeResult({
    required AuthAccount child,
    required PracticeResult result,
    required int points,
    required String challengeDate,
  }) async {}

  @override
  Future<List<RewardStatus>> loadRewards(AuthAccount child) async => [];

  @override
  Future<bool> claimReward({
    required AuthAccount child,
    required String rewardId,
  }) async => false;
}

class _FakeDailyChallengeRepository implements DailyChallengeRepository {
  const _FakeDailyChallengeRepository();

  @override
  Future<DailyChallenge> loadChallenge({
    required AuthAccount child,
    required int grade,
  }) async => DailyChallenge(
    date: '2026-12-31',
    word: const PracticeWord(
      word: 'bright',
      hint: 'Full of light or color.',
      meaning: 'Full of light or color.',
      exampleSentence: 'The bright sun warmed the room.',
      category: 'Describing',
      grade: 4,
      difficulty: WordDifficulty.easy,
    ),
    grade: grade,
  );

  @override
  Future<DailyChallengeStatus?> loadStatus(AuthAccount child) async => null;

  @override
  Future<DailyChallengeSaveResult> submit({
    required AuthAccount child,
    required PracticeResult result,
    required int grade,
  }) async => DailyChallengeSaveResult.incorrect;
}

class _FakeNotificationRepository implements NotificationPreferenceRepository {
  const _FakeNotificationRepository();

  @override
  Future<NotificationPreferences> loadForChild({
    required AuthAccount requester,
    required String targetChildId,
  }) async => const NotificationPreferences();

  @override
  Future<void> saveForChild({
    required AuthAccount guardian,
    required String targetChildId,
    required NotificationPreferences preferences,
  }) async {}

  @override
  Future<Map<String, NotificationPreferences>> linkedPreferences(
    AuthAccount guardian,
  ) async => {};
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
        profileRepository: _FakeProfileRepository(),
        learningRepository: _FakeLearningRepository(),
        dailyChallengeRepository: _FakeDailyChallengeRepository(),
        notificationRepository: _FakeNotificationRepository(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('SpellStreak'), findsOneWidget);
    expect(find.text('Hi Test Learner! Ready to learn?'), findsOneWidget);
    expect(find.text('Start practice'), findsOneWidget);
  });

  testWidgets('navigates through every main destination', (tester) async {
    await tester.pumpWidget(
      const SpellStreakApp(
        authService: _FakeAuthService(account: _testAccount),
        profileRepository: _FakeProfileRepository(),
        learningRepository: _FakeLearningRepository(),
        dailyChallengeRepository: _FakeDailyChallengeRepository(),
        notificationRepository: _FakeNotificationRepository(),
      ),
    );
    await tester.pumpAndSettle();

    for (final destination in [
      ('Practice', 'Can you spell this word?'),
      ('Games', 'Pick a game and play!'),
      ('Streaks', 'Keep your learning fire glowing!'),
      ('Profile', 'Your spelling adventure'),
      ('Progress', 'See learning growth one word at a time.'),
      ('Home', 'Hi Test Learner! Ready to learn?'),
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
        profileRepository: _FakeProfileRepository(),
        learningRepository: _FakeLearningRepository(),
        dailyChallengeRepository: _FakeDailyChallengeRepository(),
        notificationRepository: _FakeNotificationRepository(),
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
        meaning: 'Full of light or color.',
        exampleSentence: 'The bright sun warmed the room.',
        category: 'Describing',
        grade: 4,
        difficulty: WordDifficulty.easy,
      );

      expect(word.isSpelledAs(' Bright '), isTrue);
      expect(word.isSpelledAs('brigt'), isFalse);
    },
  );

  test('word database has no duplicate or incomplete records', () {
    final validation = WordDatabaseValidator.validate(WordDatabase.words);

    expect(validation.duplicates, isEmpty);
    expect(validation.incomplete, isEmpty);
    expect(validation.invalidGrades, isEmpty);
    expect(validation.isValid, isTrue);
  });

  test('word database covers grades 1 through 10', () {
    for (var grade = 1; grade <= 10; grade++) {
      expect(
        WordDatabase.words.where((word) => word.grade == grade),
        isNotEmpty,
        reason: 'Grade $grade needs words',
      );
    }
  });

  test('progress snapshot calculates accuracy and answer streaks', () {
    final now = DateTime(2026, 12, 31, 12);
    final results = [
      PracticeResult(
        word: 'cat',
        answer: 'cat',
        correct: true,
        grade: 1,
        completedAt: DateTime(2026, 12, 31, 9),
      ),
      PracticeResult(
        word: 'sun',
        answer: 'sun',
        correct: true,
        grade: 1,
        completedAt: DateTime(2026, 12, 31, 10),
      ),
      PracticeResult(
        word: 'book',
        answer: 'boook',
        correct: false,
        grade: 1,
        completedAt: DateTime(2026, 12, 31, 11),
      ),
    ];
    final snapshot = ProgressSnapshot.fromResults(
      results: results,
      words: WordDatabase.words,
      now: now,
    );

    expect(snapshot.todayAttempts, 3);
    expect(snapshot.todayWords, 3);
    expect(snapshot.todayCorrect, 2);
    expect(snapshot.todayIncorrect, 1);
    expect(snapshot.todayAccuracy, closeTo(2 / 3, 0.001));
    expect(snapshot.correctAnswerStreak, 0);
    expect(snapshot.incorrectAnswerStreak, 1);
    expect(snapshot.difficultWords, ['book']);
  });

  test('reward unlocks at configured milestones', () {
    const reward = Reward(
      id: 'test',
      title: 'Test',
      description: 'Test reward',
      kind: RewardKind.points,
      target: 25,
      icon: 'points',
    );

    expect(
      reward.isUnlocked(
        const LearningSnapshot(
          stars: 0,
          points: 24,
          wordsLearned: 0,
          longestStreak: 0,
          completedDates: 0,
        ),
      ),
      isFalse,
    );
    expect(
      reward.isUnlocked(
        const LearningSnapshot(
          stars: 0,
          points: 25,
          wordsLearned: 0,
          longestStreak: 0,
          completedDates: 0,
        ),
      ),
      isTrue,
    );
  });

  test('current streak resets after a missed day', () {
    const progress = LearningProgress(
      streak: 4,
      lastChallengeDate: '2026-12-29',
    );

    expect(progress.currentStreak(DateTime(2026, 12, 31)), 0);
    expect(progress.currentStreak(DateTime(2026, 12, 30)), 4);
  });

  testWidgets('auth page validates required fields', (tester) async {
    await tester.pumpWidget(
      const SpellStreakApp(
        authService: _FakeAuthService(),
        profileRepository: _FakeProfileRepository(),
        learningRepository: _FakeLearningRepository(),
        dailyChallengeRepository: _FakeDailyChallengeRepository(),
        notificationRepository: _FakeNotificationRepository(),
      ),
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
