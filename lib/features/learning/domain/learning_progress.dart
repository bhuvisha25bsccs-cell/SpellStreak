class LearningProgress {
  const LearningProgress({
    this.streak = 0,
    this.stars = 0,
    this.wordsLearned = 0,
    this.dailyCompleted = 0,
    this.points = 0,
    this.lastChallengeDate,
    this.longestStreak = 0,
    this.completedDates = const [],
    this.achievements = const [],
    this.difficultWords = const [],
  });

  final int streak;
  final int stars;
  final int wordsLearned;
  final int dailyCompleted;
  final int points;
  final String? lastChallengeDate;
  final int longestStreak;
  final List<String> completedDates;
  final List<String> achievements;
  final List<String> difficultWords;

  double progressFor(int dailyGoal) =>
      dailyGoal <= 0 ? 0 : (dailyCompleted / dailyGoal).clamp(0, 1).toDouble();

  Map<String, Object?> toJson() => {
    'streak': streak,
    'stars': stars,
    'wordsLearned': wordsLearned,
    'dailyCompleted': dailyCompleted,
    'points': points,
    'lastChallengeDate': lastChallengeDate,
    'longestStreak': longestStreak,
    'completedDates': completedDates,
    'achievements': achievements,
    'difficultWords': difficultWords,
  };

  factory LearningProgress.fromJson(Map<String, Object?> json) =>
      LearningProgress(
        streak: json['streak'] as int? ?? 0,
        stars: json['stars'] as int? ?? 0,
        wordsLearned: json['wordsLearned'] as int? ?? 0,
        dailyCompleted: json['dailyCompleted'] as int? ?? 0,
        points: json['points'] as int? ?? 0,
        lastChallengeDate: json['lastChallengeDate'] as String?,
        longestStreak: json['longestStreak'] as int? ?? 0,
        completedDates: (json['completedDates'] as List<dynamic>? ?? const [])
            .map((value) => value as String)
            .toList(),
        achievements: (json['achievements'] as List<dynamic>? ?? const [])
            .map((value) => value as String)
            .toList(),
        difficultWords: (json['difficultWords'] as List<dynamic>? ?? const [])
            .map((value) => value as String)
            .toList(),
      );

  int currentStreak(DateTime now) {
    final last = lastChallengeDate;
    if (last == null) return 0;
    final today = _dateKey(now);
    final yesterday = _dateKey(now.subtract(const Duration(days: 1)));
    if (last != today && last != yesterday) return 0;
    return streak;
  }

  String motivation(DateTime now) {
    final current = currentStreak(now);
    if (current <= 0) return 'A new streak can start with today’s challenge.';
    if (current == 1)
      return 'Great start! Complete tomorrow to grow your streak.';
    if (current < 7)
      return 'Keep going! Every completed day makes you stronger.';
    return 'Amazing! You are building a powerful learning streak.';
  }

  static String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
