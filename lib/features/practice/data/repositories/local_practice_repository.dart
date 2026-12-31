import '../../domain/entities/practice_word.dart';
import '../../domain/repositories/practice_repository.dart';
import '../word_database.dart';

class LocalPracticeRepository implements PracticeRepository {
  const LocalPracticeRepository();

  @override
  PracticeWord getDailyWord({int grade = 1}) {
    final words = wordsForGrade(grade);
    if (words.isEmpty) {
      throw StateError('No complete words exist for grade $grade.');
    }
    final day = DateTime.now().toUtc().difference(DateTime.utc(2020)).inDays;
    return words[day % words.length];
  }

  @override
  List<PracticeWord> wordsForGrade(int grade) => _uniqueCompleteWords(
    WordDatabase.words.where((word) => word.grade == grade && word.isComplete),
  );

  @override
  List<PracticeWord> filter({
    required int grade,
    String? category,
    WordDifficulty? difficulty,
  }) => _uniqueCompleteWords(
    WordDatabase.words.where((word) {
      if (word.grade != grade || !word.isComplete) return false;
      if (category != null && word.category != category) return false;
      if (difficulty != null && word.difficulty != difficulty) return false;
      return true;
    }),
  );

  List<PracticeWord> _uniqueCompleteWords(Iterable<PracticeWord> source) {
    final seen = <String>{};
    return [
      for (final word in source)
        if (word.isComplete && seen.add(word.word.trim().toLowerCase())) word,
    ];
  }
}
