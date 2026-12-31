import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../auth/domain/auth_account.dart';
import '../../practice/domain/entities/practice_result.dart';
import '../domain/learning_progress.dart';
import '../domain/learning_repository.dart';
import '../domain/reward.dart';
import '../../notifications/data/notification_service.dart';

class LocalLearningRepository implements LearningRepository {
  LocalLearningRepository({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(encryptedSharedPreferences: true),
          );

  static const _progressKey = 'spellstreak.learning_progress.v1';
  static const _resultsKey = 'spellstreak.practice_results.v1';
  static const _rewardsKey = 'spellstreak.rewards.v1';
  final FlutterSecureStorage _storage;

  @override
  Future<LearningProgress> loadProgress(AuthAccount child) async {
    if (!child.isChild) return const LearningProgress();
    final raw = await _storage.read(key: _progressKey);
    if (raw == null || raw.isEmpty) return const LearningProgress();
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final accountProgress = decoded[child.id] as Map<String, dynamic>?;
    return accountProgress == null
        ? const LearningProgress()
        : LearningProgress.fromJson(accountProgress);
  }

  @override
  Future<List<PracticeResult>> loadResults(AuthAccount child) async {
    if (!child.isChild) return [];
    final raw = await _storage.read(key: _resultsKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final accountResults = decoded[child.id] as List<dynamic>? ?? const [];
    return [
      for (final result in accountResults)
        PracticeResult.fromJson(result as Map<String, dynamic>),
    ];
  }

  @override
  Future<void> savePracticeResult({
    required AuthAccount child,
    required PracticeResult result,
  }) async {
    if (!child.isChild) {
      throw ArgumentError.value(
        child.role,
        'child.role',
        'Only a child account can save practice results.',
      );
    }
    final progress = await loadProgress(child);
    final difficultWords = [...progress.difficultWords];
    if (!result.correct &&
        !difficultWords.contains(result.word.toLowerCase())) {
      difficultWords.add(result.word.toLowerCase());
    }
    final achievements = [...progress.achievements];
    if (result.correct && !achievements.contains('First correct word')) {
      achievements.add('First correct word');
    }
    final updatedProgress = LearningProgress(
      streak: progress.streak,
      stars: progress.stars + (result.correct ? 1 : 0),
      wordsLearned: progress.wordsLearned + (result.correct ? 1 : 0),
      dailyCompleted: progress.dailyCompleted + (result.correct ? 1 : 0),
      points: progress.points,
      lastChallengeDate: progress.lastChallengeDate,
      longestStreak: progress.longestStreak,
      completedDates: progress.completedDates,
      achievements: achievements,
      difficultWords: difficultWords,
    );
    await _writeProgress(child.id, updatedProgress);
    await _appendResult(child.id, result);
    await _evaluateRewards(child, updatedProgress);
  }

  @override
  Future<void> saveDailyChallengeResult({
    required AuthAccount child,
    required PracticeResult result,
    required int points,
    required String challengeDate,
  }) async {
    if (!child.isChild) {
      throw ArgumentError.value(
        child.role,
        'child.role',
        'Only a child account can save daily challenges.',
      );
    }
    final progress = await loadProgress(child);
    final achievements = [...progress.achievements];
    if (result.correct && !achievements.contains('Daily challenge')) {
      achievements.add('Daily challenge');
    }
    final difficultWords = [...progress.difficultWords];
    if (!result.correct &&
        !difficultWords.contains(result.word.toLowerCase())) {
      difficultWords.add(result.word.toLowerCase());
    }
    var streak = progress.streak;
    final completedDates = [...progress.completedDates];
    if (result.correct && !completedDates.contains(challengeDate)) {
      completedDates.add(challengeDate);
    }
    if (result.correct) {
      final yesterday = _dateKey(
        DateTime.now().subtract(const Duration(days: 1)),
      );
      if (progress.lastChallengeDate == yesterday) {
        streak++;
      } else if (progress.lastChallengeDate != challengeDate) {
        streak = 1;
      }
    }
    final updated = LearningProgress(
      streak: streak,
      stars: progress.stars + (result.correct ? 1 : 0),
      wordsLearned: progress.wordsLearned + (result.correct ? 1 : 0),
      dailyCompleted: progress.dailyCompleted + (result.correct ? 1 : 0),
      points: progress.points + (result.correct ? points : 0),
      lastChallengeDate: result.correct
          ? challengeDate
          : progress.lastChallengeDate,
      longestStreak: result.correct
          ? max(progress.longestStreak, streak)
          : progress.longestStreak,
      completedDates: result.correct ? completedDates : progress.completedDates,
      achievements: achievements,
      difficultWords: difficultWords,
    );
    await _writeProgress(child.id, updated);
    await _appendResult(child.id, result);
    await _evaluateRewards(child, updated);
  }

  @override
  Future<List<RewardStatus>> loadRewards(AuthAccount child) async {
    if (!child.isChild) return [];
    final raw = await _storage.read(key: _rewardsKey);
    if (raw == null || raw.isEmpty) {
      return [
        for (final reward in RewardCatalog.rewards)
          RewardStatus(reward: reward, unlocked: false, claimed: false),
      ];
    }
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final account = decoded[child.id] as Map<String, dynamic>? ?? {};
    return [
      for (final reward in RewardCatalog.rewards)
        RewardStatus.fromJson(
          reward,
          (account[reward.id] as Map<String, dynamic>?) ?? {},
        ),
    ];
  }

  @override
  Future<bool> claimReward({
    required AuthAccount child,
    required String rewardId,
  }) async {
    if (!child.isChild) return false;
    final statuses = await loadRewards(child);
    RewardStatus? status;
    for (final item in statuses) {
      if (item.reward.id == rewardId) {
        status = item;
        break;
      }
    }
    if (status == null || !status.unlocked || status.claimed) return false;
    final raw = await _storage.read(key: _rewardsKey);
    final decoded = raw == null || raw.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(raw) as Map<String, dynamic>;
    final account = (decoded[child.id] as Map<String, dynamic>?) ?? {};
    account[rewardId] = {'unlocked': true, 'claimed': true};
    decoded[child.id] = account;
    await _storage.write(key: _rewardsKey, value: jsonEncode(decoded));
    return true;
  }

  Future<void> _evaluateRewards(
    AuthAccount child,
    LearningProgress progress,
  ) async {
    final statuses = await loadRewards(child);
    final snapshot = LearningSnapshot(
      stars: progress.stars,
      points: progress.points,
      wordsLearned: progress.wordsLearned,
      longestStreak: progress.longestStreak,
      completedDates: progress.completedDates.length,
    );
    final raw = await _storage.read(key: _rewardsKey);
    final decoded = raw == null || raw.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(raw) as Map<String, dynamic>;
    final account = (decoded[child.id] as Map<String, dynamic>?) ?? {};
    for (final status in statuses) {
      final wasClaimed = status.claimed;
      final unlocked = status.reward.isUnlocked(snapshot);
      account[status.reward.id] = {'unlocked': unlocked, 'claimed': wasClaimed};
      if (unlocked && !status.unlocked) {
        await NotificationService.showAchievement();
      }
    }
    decoded[child.id] = account;
    await _storage.write(key: _rewardsKey, value: jsonEncode(decoded));
  }

  Future<void> _writeProgress(
    String accountId,
    LearningProgress progress,
  ) async {
    final raw = await _storage.read(key: _progressKey);
    final decoded = raw == null || raw.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(raw) as Map<String, dynamic>;
    decoded[accountId] = progress.toJson();
    await _storage.write(key: _progressKey, value: jsonEncode(decoded));
  }

  Future<void> _appendResult(String accountId, PracticeResult result) async {
    final raw = await _storage.read(key: _resultsKey);
    final decoded = raw == null || raw.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(raw) as Map<String, dynamic>;
    final accountResults = (decoded[accountId] as List<dynamic>? ?? const [])
        .map((value) => value as Map<String, dynamic>)
        .toList();
    accountResults.add(result.toJson());
    decoded[accountId] = accountResults;
    await _storage.write(key: _resultsKey, value: jsonEncode(decoded));
  }

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
