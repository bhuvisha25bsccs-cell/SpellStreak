import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/domain/auth_account.dart';
import '../../practice/domain/entities/practice_result.dart';
import '../domain/learning_progress.dart';
import '../domain/learning_repository.dart';
import '../domain/reward.dart';

class SupabaseLearningRepository implements LearningRepository {
  SupabaseLearningRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  @override
  Future<LearningProgress> loadProgress(AuthAccount child) async {
    if (!child.isChild) return const LearningProgress();
    final row = await _client
        .from('learning_progress')
        .select()
        .eq('account_id', child.id)
        .maybeSingle();
    if (row == null) return const LearningProgress();
    return LearningProgress(
      streak: row['streak'] as int,
      stars: row['stars'] as int,
      wordsLearned: row['words_learned'] as int,
      dailyCompleted: row['daily_completed'] as int,
      points: row['points'] as int,
      lastChallengeDate: row['last_challenge_date'] as String?,
      longestStreak: row['longest_streak'] as int,
      completedDates: (row['completed_dates'] as List<dynamic>).cast<String>(),
      achievements: (row['achievements'] as List<dynamic>).cast<String>(),
      difficultWords: (row['difficult_words'] as List<dynamic>).cast<String>(),
    );
  }

  @override
  Future<List<PracticeResult>> loadResults(AuthAccount child) async {
    if (!child.isChild) return [];
    final rows = await _client
        .from('practice_results')
        .select()
        .eq('account_id', child.id)
        .order('completed_at');
    return [
      for (final row in rows as List<dynamic>)
        PracticeResult(
          word: row['word'] as String,
          answer: row['answer'] as String,
          correct: row['correct'] as bool,
          grade: row['grade'] as int,
          completedAt: DateTime.parse(row['completed_at'] as String),
          durationSeconds: row['duration_seconds'] as int? ?? 0,
        ),
    ];
  }

  @override
  Future<void> savePracticeResult({
    required AuthAccount child,
    required PracticeResult result,
  }) async {
    if (!child.isChild) return;
    final progress = await loadProgress(child);
    final difficult = [...progress.difficultWords];
    if (!result.correct && !difficult.contains(result.word.toLowerCase())) {
      difficult.add(result.word.toLowerCase());
    }
    final achievements = [...progress.achievements];
    if (result.correct && !achievements.contains('First correct word')) {
      achievements.add('First correct word');
    }
    await Future.wait([
      _client.from('practice_results').insert({
        'account_id': child.id,
        'word': result.word,
        'answer': result.answer,
        'correct': result.correct,
        'grade': result.grade,
        'duration_seconds': result.durationSeconds,
        'completed_at': result.completedAt.toUtc().toIso8601String(),
      }),
      _upsertProgress(
        child.id,
        LearningProgress(
          streak: progress.streak,
          stars: progress.stars + (result.correct ? 1 : 0),
          wordsLearned: progress.wordsLearned + (result.correct ? 1 : 0),
          dailyCompleted: progress.dailyCompleted + (result.correct ? 1 : 0),
          points: progress.points,
          lastChallengeDate: progress.lastChallengeDate,
          longestStreak: progress.longestStreak,
          completedDates: progress.completedDates,
          achievements: achievements,
          difficultWords: difficult,
        ),
      ),
    ]);
    await _evaluateRewards(
      child,
      LearningProgress(
        streak: progress.streak,
        stars: progress.stars + (result.correct ? 1 : 0),
        wordsLearned: progress.wordsLearned + (result.correct ? 1 : 0),
        dailyCompleted: progress.dailyCompleted + (result.correct ? 1 : 0),
        points: progress.points,
        lastChallengeDate: progress.lastChallengeDate,
        longestStreak: progress.longestStreak,
        completedDates: progress.completedDates,
        achievements: achievements,
        difficultWords: difficult,
      ),
    );
  }

  @override
  Future<void> saveDailyChallengeResult({
    required AuthAccount child,
    required PracticeResult result,
    required int points,
    required String challengeDate,
  }) async {
    if (!child.isChild) return;
    final progress = await loadProgress(child);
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
    final achievements = [...progress.achievements];
    if (result.correct && !achievements.contains('Daily challenge')) {
      achievements.add('Daily challenge');
    }
    final difficult = [...progress.difficultWords];
    if (!result.correct && !difficult.contains(result.word.toLowerCase())) {
      difficult.add(result.word.toLowerCase());
    }
    await Future.wait([
      _client.from('practice_results').insert({
        'account_id': child.id,
        'word': result.word,
        'answer': result.answer,
        'correct': result.correct,
        'grade': result.grade,
        'duration_seconds': result.durationSeconds,
        'completed_at': result.completedAt.toUtc().toIso8601String(),
      }),
      _upsertProgress(
        child.id,
        LearningProgress(
          streak: streak,
          stars: progress.stars + (result.correct ? 1 : 0),
          wordsLearned: progress.wordsLearned + (result.correct ? 1 : 0),
          dailyCompleted: progress.dailyCompleted + (result.correct ? 1 : 0),
          points: progress.points + (result.correct ? points : 0),
          lastChallengeDate: result.correct
              ? challengeDate
              : progress.lastChallengeDate,
          longestStreak: result.correct
              ? (progress.longestStreak > streak
                    ? progress.longestStreak
                    : streak)
              : progress.longestStreak,
          completedDates: result.correct
              ? completedDates
              : progress.completedDates,
          achievements: achievements,
          difficultWords: difficult,
        ),
      ),
    ]);
    await _evaluateRewards(
      child,
      LearningProgress(
        streak: streak,
        stars: progress.stars + (result.correct ? 1 : 0),
        wordsLearned: progress.wordsLearned + (result.correct ? 1 : 0),
        dailyCompleted: progress.dailyCompleted + (result.correct ? 1 : 0),
        points: progress.points + (result.correct ? points : 0),
        lastChallengeDate: result.correct
            ? challengeDate
            : progress.lastChallengeDate,
        longestStreak: result.correct
            ? (progress.longestStreak > streak
                  ? progress.longestStreak
                  : streak)
            : progress.longestStreak,
        completedDates: result.correct
            ? completedDates
            : progress.completedDates,
        achievements: achievements,
        difficultWords: difficult,
      ),
    );
  }

  @override
  Future<List<RewardStatus>> loadRewards(AuthAccount child) async {
    if (!child.isChild) return [];
    final rows = await _client
        .from('rewards')
        .select()
        .eq('account_id', child.id);
    final byId = {
      for (final row in rows as List<dynamic>) row['reward_id'] as String: row,
    };
    return [
      for (final reward in RewardCatalog.rewards)
        RewardStatus(
          reward: reward,
          unlocked: byId[reward.id]?['unlocked'] as bool? ?? false,
          claimed: byId[reward.id]?['claimed'] as bool? ?? false,
        ),
    ];
  }

  @override
  Future<bool> claimReward({
    required AuthAccount child,
    required String rewardId,
  }) async {
    if (!child.isChild) return false;
    final row = await _client
        .from('rewards')
        .select()
        .eq('account_id', child.id)
        .eq('reward_id', rewardId)
        .maybeSingle();
    if (row == null || row['unlocked'] != true || row['claimed'] == true) {
      return false;
    }
    await _client
        .from('rewards')
        .update({'claimed': true})
        .eq('account_id', child.id)
        .eq('reward_id', rewardId);
    return true;
  }

  Future<void> _upsertProgress(
    String accountId,
    LearningProgress progress,
  ) async {
    await _client.from('learning_progress').upsert({
      'account_id': accountId,
      'streak': progress.streak,
      'longest_streak': progress.longestStreak,
      'stars': progress.stars,
      'points': progress.points,
      'words_learned': progress.wordsLearned,
      'daily_completed': progress.dailyCompleted,
      'last_challenge_date': progress.lastChallengeDate,
      'completed_dates': progress.completedDates,
      'achievements': progress.achievements,
      'difficult_words': progress.difficultWords,
    });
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
    for (final status in statuses) {
      await _client.from('rewards').upsert({
        'account_id': child.id,
        'reward_id': status.reward.id,
        'unlocked': status.reward.isUnlocked(snapshot),
        'claimed': status.claimed,
      });
    }
  }

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
