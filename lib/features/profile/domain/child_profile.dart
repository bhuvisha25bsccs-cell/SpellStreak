enum LearningFocus { mixed, phonics, vocabulary, spelling }

enum LearningDifficulty { easy, medium, challenge }

class ChildProfile {
  const ChildProfile({
    required this.accountId,
    required this.name,
    required this.avatar,
    required this.details,
    required this.grade,
    required this.focus,
    required this.difficulty,
    required this.dailyGoal,
  });

  final String accountId;
  final String name;
  final String avatar;
  final String details;
  final int grade;
  final LearningFocus focus;
  final LearningDifficulty difficulty;
  final int dailyGoal;

  ChildProfile copyWith({
    String? name,
    String? avatar,
    String? details,
    int? grade,
    LearningFocus? focus,
    LearningDifficulty? difficulty,
    int? dailyGoal,
  }) => ChildProfile(
    accountId: accountId,
    name: name ?? this.name,
    avatar: avatar ?? this.avatar,
    details: details ?? this.details,
    grade: grade ?? this.grade,
    focus: focus ?? this.focus,
    difficulty: difficulty ?? this.difficulty,
    dailyGoal: dailyGoal ?? this.dailyGoal,
  );

  Map<String, Object?> toJson() => {
    'accountId': accountId,
    'name': name,
    'avatar': avatar,
    'details': details,
    'grade': grade,
    'focus': focus.name,
    'difficulty': difficulty.name,
    'dailyGoal': dailyGoal,
  };

  factory ChildProfile.fromJson(Map<String, Object?> json) => ChildProfile(
    accountId: json['accountId']! as String,
    name: json['name']! as String,
    avatar: json['avatar']! as String,
    details: json['details']! as String,
    grade: json['grade']! as int,
    focus: LearningFocus.values.byName(json['focus']! as String),
    difficulty: LearningDifficulty.values.byName(json['difficulty']! as String),
    dailyGoal: json['dailyGoal']! as int,
  );
}
