import '../../auth/domain/auth_account.dart';
import 'competition.dart';

abstract interface class CompetitionRepository {
  Future<DailyCompetition> loadCompetition({
    required AuthAccount child,
    required int grade,
  });
  Future<CompetitionStatus?> loadStatus({
    required AuthAccount child,
    required int grade,
  });
  Future<CompetitionSubmitResult> submit({
    required AuthAccount child,
    required int grade,
    required List<CompetitionAnswer> answers,
  });
  Future<List<LeaderboardEntry>> loadLeaderboard({required int grade});
}

class CompetitionException implements Exception {
  const CompetitionException(this.message);

  final String message;

  @override
  String toString() => message;
}
