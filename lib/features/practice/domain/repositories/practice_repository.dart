import '../entities/practice_word.dart';

abstract interface class PracticeRepository {
  PracticeWord getDailyWord({int grade = 1});
  List<PracticeWord> wordsForGrade(int grade);
  List<PracticeWord> filter({
    required int grade,
    String? category,
    WordDifficulty? difficulty,
  });
}
