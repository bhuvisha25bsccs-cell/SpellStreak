import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/domain/auth_account.dart';
import '../../practice/domain/entities/practice_word.dart';
import '../../profile/domain/profile_repository.dart';
import '../domain/competition.dart';
import '../domain/competition_repository.dart';

class SupabaseCompetitionRepository implements CompetitionRepository {
  SupabaseCompetitionRepository({
    ProfileRepository? profileRepository,
    SupabaseClient? client,
  }) : _profileRepository = profileRepository,
       _client = client ?? Supabase.instance.client;

  final ProfileRepository? _profileRepository;
  final SupabaseClient _client;

  @override
  Future<DailyCompetition> loadCompetition({
    required AuthAccount child,
    required int grade,
  }) async {
    final rows = await _client.rpc(
      'get_daily_competition',
      params: {'p_grade': grade},
    );
    final words = [
      for (final row in rows as List<dynamic>)
        PracticeWord(
          word: row['word'] as String,
          hint: row['hint'] as String,
          meaning: row['meaning'] as String,
          exampleSentence: row['example_sentence'] as String,
          category: row['category'] as String,
          grade: row['grade'] as int,
          difficulty: WordDifficulty.values.byName(
            row['difficulty'] as String,
          ),
        ),
    ];
    return DailyCompetition(
      date: _dateKey(DateTime.now()),
      grade: grade,
      words: words,
    );
  }

  @override
  Future<CompetitionStatus?> loadStatus({
    required AuthAccount child,
    required int grade,
  }) async {
    final row = await _client
        .from('competition_status')
        .select()
        .eq('account_id', child.id)
        .eq('grade', grade)
        .maybeSingle();
    if (row == null) return null;
    final status = CompetitionStatus(
      date: row['date'] as String,
      grade: row['grade'] as int,
      completed: row['completed'] as bool,
      verifiedScore: row['verified_score'] as int,
      participantCount: row['participant_count'] as int,
      rank: row['rank'] as int,
    );
    return status.date == _dateKey(DateTime.now()) ? status : null;
  }

  @override
  Future<CompetitionSubmitResult> submit({
    required AuthAccount child,
    required int grade,
    required List<CompetitionAnswer> answers,
  }) async {
    final response = await _client.rpc(
      'submit_competition',
      params: {
        'p_grade': grade,
        'p_answers': [
          for (final answer in answers) answer.toJson(),
        ],
      },
    );
    final data = response as Map<String, dynamic>;
    if (data['duplicate'] == true) {
      return CompetitionSubmitResult.duplicate;
    }
    return CompetitionSubmitResult.submitted;
  }

  @override
  Future<List<LeaderboardEntry>> loadLeaderboard({
    required int grade,
  }) async {
    final rows = await _client
        .from('leaderboard_public')
        .select()
        .eq('grade', grade)
        .eq('date', _dateKey(DateTime.now()))
        .order('verified_points', ascending: false);
    return [
      for (var index = 0; index < (rows as List<dynamic>).length; index++)
        LeaderboardEntry(
          displayName: rows[index]['display_name'] as String,
          avatar: rows[index]['avatar'] as String,
          verifiedPoints: rows[index]['verified_points'] as int,
          rank: index + 1,
        ),
    ];
  }

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
