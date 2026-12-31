enum RewardKind { star, points, words, streak, completedDays }

class Reward {
  const Reward({
    required this.id,
    required this.title,
    required this.description,
    required this.kind,
    required this.target,
    required this.icon,
  });

  final String id;
  final String title;
  final String description;
  final RewardKind kind;
  final int target;
  final String icon;

  bool isUnlocked(LearningSnapshot snapshot) => switch (kind) {
    RewardKind.star => snapshot.stars >= target,
    RewardKind.points => snapshot.points >= target,
    RewardKind.words => snapshot.wordsLearned >= target,
    RewardKind.streak => snapshot.longestStreak >= target,
    RewardKind.completedDays => snapshot.completedDates >= target,
  };
}

class LearningSnapshot {
  const LearningSnapshot({
    required this.stars,
    required this.points,
    required this.wordsLearned,
    required this.longestStreak,
    required this.completedDates,
  });

  final int stars;
  final int points;
  final int wordsLearned;
  final int longestStreak;
  final int completedDates;
}

class RewardStatus {
  const RewardStatus({
    required this.reward,
    required this.unlocked,
    required this.claimed,
  });

  final Reward reward;
  final bool unlocked;
  final bool claimed;

  Map<String, Object?> toJson() => {'unlocked': unlocked, 'claimed': claimed};

  factory RewardStatus.fromJson(Reward reward, Map<String, Object?> json) =>
      RewardStatus(
        reward: reward,
        unlocked: json['unlocked'] as bool? ?? false,
        claimed: json['claimed'] as bool? ?? false,
      );
}

abstract final class RewardCatalog {
  static const rewards = <Reward>[
    Reward(
      id: 'first_star',
      title: 'First Star',
      description: 'Earn your first star.',
      kind: RewardKind.star,
      target: 1,
      icon: 'star',
    ),
    Reward(
      id: 'word_explorer',
      title: 'Word Explorer',
      description: 'Learn 10 words.',
      kind: RewardKind.words,
      target: 10,
      icon: 'book',
    ),
    Reward(
      id: 'point_collector',
      title: 'Point Collector',
      description: 'Earn 25 points.',
      kind: RewardKind.points,
      target: 25,
      icon: 'points',
    ),
    Reward(
      id: 'three_day_streak',
      title: '3 Day Streak',
      description: 'Complete daily challenges for 3 days.',
      kind: RewardKind.streak,
      target: 3,
      icon: 'fire',
    ),
    Reward(
      id: 'five_days',
      title: 'Five Day Hero',
      description: 'Complete 5 daily challenge days.',
      kind: RewardKind.completedDays,
      target: 5,
      icon: 'calendar',
    ),
    Reward(
      id: 'seven_day_streak',
      title: 'Week Warrior',
      description: 'Reach a 7 day streak.',
      kind: RewardKind.streak,
      target: 7,
      icon: 'trophy',
    ),
  ];
}
