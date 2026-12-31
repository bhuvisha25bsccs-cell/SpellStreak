class LearningProgress {
  const LearningProgress({
    this.streak = 0,
    this.stars = 0,
    this.wordsLearned = 0,
    this.dailyCompleted = 0,
    this.points = 0,
    this.lastChallengeDate,
    this.achievements = const [],
    this.difficultWords = const [],
  });

  final int streak;
  final int stars;
  final int wordsLearned;
  final int dailyCompleted;
  final int points;
  final String? lastChallengeDate;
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
        achievements: (json['achievements'] as List<dynamic>? ?? const [])
            .map((value) => value as String)
            .toList(),
        difficultWords: (json['difficultWords'] as List<dynamic>? ?? const [])
            .map((value) => value as String)
            .toList(),
      );
}
