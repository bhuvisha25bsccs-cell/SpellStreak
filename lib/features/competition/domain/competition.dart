import '../../practice/domain/entities/practice_word.dart';

class CompetitionAnswer {
  const CompetitionAnswer({required this.word, required this.answer});

  final String word;
  final String answer;

  Map<String, Object?> toJson() => {'word': word, 'answer': answer};

  factory CompetitionAnswer.fromJson(Map<String, Object?> json) =>
      CompetitionAnswer(
        word: json['word']! as String,
        answer: json['answer']! as String,
      );
}

class DailyCompetition {
  const DailyCompetition({
    required this.date,
    required this.grade,
    required this.words,
  });

  final String date;
  final int grade;
  final List<PracticeWord> words;
}

class CompetitionStatus {
  const CompetitionStatus({
    required this.date,
    required this.grade,
    required this.completed,
    required this.verifiedScore,
    required this.participantCount,
    required this.rank,
  });

  final String date;
  final int grade;
  final bool completed;
  final int verifiedScore;
  final int participantCount;
  final int rank;

  Map<String, Object?> toJson() => {
    'date': date,
    'grade': grade,
    'completed': completed,
    'verifiedScore': verifiedScore,
    'participantCount': participantCount,
    'rank': rank,
  };

  factory CompetitionStatus.fromJson(Map<String, Object?> json) =>
      CompetitionStatus(
        date: json['date']! as String,
        grade: json['grade']! as int,
        completed: json['completed']! as bool,
        verifiedScore: json['verifiedScore']! as int,
        participantCount: json['participantCount']! as int,
        rank: json['rank']! as int,
      );
}

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.displayName,
    required this.avatar,
    required this.verifiedPoints,
    required this.rank,
  });

  final String displayName;
  final String avatar;
  final int verifiedPoints;
  final int rank;
}

enum CompetitionSubmitResult { submitted, duplicate }
