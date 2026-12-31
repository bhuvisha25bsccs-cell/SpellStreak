import '../../auth/domain/auth_account.dart';
import '../../practice/domain/entities/practice_result.dart';
import 'learning_progress.dart';
import 'reward.dart';

abstract interface class LearningRepository {
  Future<LearningProgress> loadProgress(AuthAccount child);
  Future<List<PracticeResult>> loadResults(AuthAccount child);
  Future<void> savePracticeResult({
    required AuthAccount child,
    required PracticeResult result,
  });
  Future<void> saveDailyChallengeResult({
    required AuthAccount child,
    required PracticeResult result,
    required int points,
    required String challengeDate,
  });
  Future<List<RewardStatus>> loadRewards(AuthAccount child);
  Future<bool> claimReward({
    required AuthAccount child,
    required String rewardId,
  });
}
