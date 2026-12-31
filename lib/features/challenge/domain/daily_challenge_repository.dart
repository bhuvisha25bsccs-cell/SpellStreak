import '../../auth/domain/auth_account.dart';
import '../../practice/domain/entities/practice_result.dart';
import 'daily_challenge.dart';

abstract interface class DailyChallengeRepository {
  Future<DailyChallenge> loadChallenge({
    required AuthAccount child,
    required int grade,
  });
  Future<DailyChallengeStatus?> loadStatus(AuthAccount child);
  Future<DailyChallengeSaveResult> submit({
    required AuthAccount child,
    required PracticeResult result,
    required int grade,
  });
}
