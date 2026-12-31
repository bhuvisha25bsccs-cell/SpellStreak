class NotificationPreferences {
  const NotificationPreferences({
    this.dailyPractice = true,
    this.unfinishedChallenge = true,
    this.streak = true,
    this.achievement = true,
  });

  final bool dailyPractice;
  final bool unfinishedChallenge;
  final bool streak;
  final bool achievement;

  NotificationPreferences copyWith({
    bool? dailyPractice,
    bool? unfinishedChallenge,
    bool? streak,
    bool? achievement,
  }) => NotificationPreferences(
    dailyPractice: dailyPractice ?? this.dailyPractice,
    unfinishedChallenge: unfinishedChallenge ?? this.unfinishedChallenge,
    streak: streak ?? this.streak,
    achievement: achievement ?? this.achievement,
  );

  Map<String, Object?> toJson() => {
    'dailyPractice': dailyPractice,
    'unfinishedChallenge': unfinishedChallenge,
    'streak': streak,
    'achievement': achievement,
  };

  factory NotificationPreferences.fromJson(Map<String, Object?> json) =>
      NotificationPreferences(
        dailyPractice: json['dailyPractice'] as bool? ?? true,
        unfinishedChallenge: json['unfinishedChallenge'] as bool? ?? true,
        streak: json['streak'] as bool? ?? true,
        achievement: json['achievement'] as bool? ?? true,
      );
}
