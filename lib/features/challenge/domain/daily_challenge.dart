import '../../practice/domain/entities/practice_word.dart';

class DailyChallengeStatus {
  const DailyChallengeStatus({
    required this.date,
    required this.word,
    required this.completed,
    required this.points,
    required this.streak,
  });

  final String date;
  final String word;
  final bool completed;
  final int points;
  final int streak;

  Map<String, Object?> toJson() => {
    'date': date,
    'word': word,
    'completed': completed,
    'points': points,
    'streak': streak,
  };

  factory DailyChallengeStatus.fromJson(Map<String, Object?> json) =>
      DailyChallengeStatus(
        date: json['date']! as String,
        word: json['word']! as String,
        completed: json['completed']! as bool,
        points: json['points']! as int,
        streak: json['streak']! as int,
      );
}

enum DailyChallengeSaveResult { correct, incorrect, duplicate }

class DailyChallenge {
  const DailyChallenge({
    required this.date,
    required this.word,
    required this.grade,
  });

  final String date;
  final PracticeWord word;
  final int grade;
}
