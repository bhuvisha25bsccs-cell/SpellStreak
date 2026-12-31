class PracticeResult {
  const PracticeResult({
    required this.word,
    required this.answer,
    required this.correct,
    required this.grade,
    required this.completedAt,
    this.durationSeconds = 0,
  });

  final String word;
  final String answer;
  final bool correct;
  final int grade;
  final DateTime completedAt;
  final int durationSeconds;

  Map<String, Object?> toJson() => {
    'word': word,
    'answer': answer,
    'correct': correct,
    'grade': grade,
    'completedAt': completedAt.toUtc().toIso8601String(),
    'durationSeconds': durationSeconds,
  };

  factory PracticeResult.fromJson(Map<String, Object?> json) => PracticeResult(
    word: json['word']! as String,
    answer: json['answer']! as String,
    correct: json['correct']! as bool,
    grade: json['grade']! as int,
    completedAt: DateTime.parse(json['completedAt']! as String),
    durationSeconds: json['durationSeconds'] as int? ?? 0,
  );
}
