import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/domain/auth_account.dart';
import '../../learning/domain/learning_repository.dart';
import '../../practice/data/repositories/local_practice_repository.dart';
import '../../practice/domain/entities/practice_result.dart';
import '../../practice/domain/repositories/practice_repository.dart';
import '../domain/daily_challenge.dart';
import '../domain/daily_challenge_repository.dart';

class SupabaseDailyChallengeRepository
    implements DailyChallengeRepository {
  SupabaseDailyChallengeRepository({
    required LearningRepository learningRepository,
    PracticeRepository? practiceRepository,
    SupabaseClient? client,
  }) : _learningRepository = learningRepository,
       _practiceRepository =
           practiceRepository ?? const LocalPracticeRepository(),
       _client = client ?? Supabase.instance.client;

  static const _points = 5;
  final LearningRepository _learningRepository;
  final PracticeRepository _practiceRepository;
  final SupabaseClient _client;

  @override
  Future<DailyChallenge> loadChallenge({
    required AuthAccount child,
    required int grade,
  }) async {
    final date = _dateKey(DateTime.now());
    final words = _practiceRepository.wordsForGrade(grade);
    final seed = int.parse(date.replaceAll('-', '')) + grade;
    final word = words[(seed + grade) % words.length];
    return DailyChallenge(date: date, word: word, grade: grade);
  }

  @override
  Future<DailyChallengeStatus?> loadStatus(AuthAccount child) async {
    final row = await _client
        .from('daily_challenge_status')
        .select()
        .eq('account_id', child.id)
        .maybeSingle();
    if (row == null) return null;
    final status = DailyChallengeStatus(
      date: row['date'] as String,
      word: row['word'] as String,
      completed: row['completed'] as bool,
      points: row['points'] as int,
      streak: row['streak'] as int,
    );
    return status.date == _dateKey(DateTime.now()) ? status : null;
  }

  @override
  Future<DailyChallengeSaveResult> submit({
    required AuthAccount child,
    required PracticeResult result,
    required int grade,
  }) async {
    final challenge = await loadChallenge(child: child, grade: grade);
    final status = await loadStatus(child);
    if (status != null &&
        status.date == challenge.date &&
        status.completed) {
      return DailyChallengeSaveResult.duplicate;
    }
    await _learningRepository.saveDailyChallengeResult(
      child: child,
      result: result,
      points: _points,
      challengeDate: challenge.date,
    );
    if (!result.correct) return DailyChallengeSaveResult.incorrect;
    final progress = await _learningRepository.loadProgress(child);
    await _client.from('daily_challenge_status').upsert({
      'account_id': child.id,
      'date': challenge.date,
      'word': challenge.word.word,
      'completed': true,
      'points': _points,
      'streak': progress.streak,
    });
    return DailyChallengeSaveResult.correct;
  }

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
