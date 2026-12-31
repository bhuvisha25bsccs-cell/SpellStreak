import '../../practice/domain/entities/practice_result.dart';
import '../../practice/domain/entities/practice_word.dart';

class CategoryPerformance {
  const CategoryPerformance({
    required this.category,
    required this.attempts,
    required this.correct,
  });

  final String category;
  final int attempts;
  final int correct;
  double get accuracy => attempts == 0 ? 0 : correct / attempts;
}

class ProgressSnapshot {
  const ProgressSnapshot({
    required this.todayAttempts,
    required this.todayWords,
    required this.todayCorrect,
    required this.todayIncorrect,
    required this.todayAccuracy,
    required this.weekAttempts,
    required this.weekCorrect,
    required this.weekAccuracy,
    required this.correctAnswerStreak,
    required this.incorrectAnswerStreak,
    required this.categoryPerformance,
    required this.difficultWords,
  });

  final int todayAttempts;
  final int todayWords;
  final int todayCorrect;
  final int todayIncorrect;
  final double todayAccuracy;
  final int weekAttempts;
  final int weekCorrect;
  final double weekAccuracy;
  final int correctAnswerStreak;
  final int incorrectAnswerStreak;
  final List<CategoryPerformance> categoryPerformance;
  final List<String> difficultWords;

  static ProgressSnapshot fromResults({
    required List<PracticeResult> results,
    required List<PracticeWord> words,
    required DateTime now,
  }) {
    final today = _dateKey(now);
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    final weekStartKey = _dateKey(
      DateTime(weekStart.year, weekStart.month, weekStart.day),
    );
    final sorted = [...results]
      ..sort((a, b) => a.completedAt.compareTo(b.completedAt));
    final todayResults = sorted.where(
      (result) => _dateKey(result.completedAt) == today,
    );
    final weekResults = sorted.where(
      (result) => _dateKey(result.completedAt).compareTo(weekStartKey) >= 0,
    );
    final todayList = todayResults.toList();
    final weekList = weekResults.toList();
    final todayCorrect = todayList.where((result) => result.correct).length;
    final weekCorrect = weekList.where((result) => result.correct).length;

    var correctStreak = 0;
    var incorrectStreak = 0;
    if (sorted.isNotEmpty) {
      final latest = sorted.last.correct;
      for (var index = sorted.length - 1; index >= 0; index--) {
        if (sorted[index].correct == latest) {
          if (latest) {
            correctStreak++;
          } else {
            incorrectStreak++;
          }
        } else {
          break;
        }
      }
    }

    final wordBySpelling = {
      for (final word in words) word.word.toLowerCase(): word,
    };
    final categoryAttempts = <String, int>{};
    final categoryCorrect = <String, int>{};
    final difficult = <String>{};
    for (final result in sorted) {
      final word = wordBySpelling[result.word.toLowerCase()];
      if (word != null) {
        categoryAttempts[word.category] =
            (categoryAttempts[word.category] ?? 0) + 1;
        if (result.correct) {
          categoryCorrect[word.category] =
              (categoryCorrect[word.category] ?? 0) + 1;
        }
      }
      if (!result.correct) difficult.add(result.word.toLowerCase());
    }
    final categories = [
      for (final category in categoryAttempts.keys)
        CategoryPerformance(
          category: category,
          attempts: categoryAttempts[category]!,
          correct: categoryCorrect[category] ?? 0,
        ),
    ]..sort((a, b) => b.attempts.compareTo(a.attempts));

    return ProgressSnapshot(
      todayAttempts: todayList.length,
      todayWords: todayList
          .map((result) => result.word.toLowerCase())
          .toSet()
          .length,
      todayCorrect: todayCorrect,
      todayIncorrect: todayList.length - todayCorrect,
      todayAccuracy: todayList.isEmpty ? 0 : todayCorrect / todayList.length,
      weekAttempts: weekList.length,
      weekCorrect: weekCorrect,
      weekAccuracy: weekList.isEmpty ? 0 : weekCorrect / weekList.length,
      correctAnswerStreak: correctStreak,
      incorrectAnswerStreak: incorrectStreak,
      categoryPerformance: categories,
      difficultWords: difficult.toList()..sort(),
    );
  }

  static String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
