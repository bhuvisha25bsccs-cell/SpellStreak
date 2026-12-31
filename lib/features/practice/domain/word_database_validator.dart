import 'entities/practice_word.dart';

class WordDatabaseValidation {
  const WordDatabaseValidation({
    required this.duplicates,
    required this.incomplete,
    required this.invalidGrades,
  });

  final List<String> duplicates;
  final List<String> incomplete;
  final List<String> invalidGrades;
  bool get isValid =>
      duplicates.isEmpty && incomplete.isEmpty && invalidGrades.isEmpty;
}

abstract final class WordDatabaseValidator {
  static WordDatabaseValidation validate(List<PracticeWord> words) {
    final seen = <String>{};
    final duplicates = <String>[];
    final incomplete = <String>[];
    final invalidGrades = <String>[];
    for (final word in words) {
      final normalized = word.word.trim().toLowerCase();
      if (!seen.add(normalized)) duplicates.add(word.word);
      if (!word.isComplete) incomplete.add(word.word);
      if (word.grade < 1 || word.grade > 10) {
        invalidGrades.add(word.word);
      }
    }
    return WordDatabaseValidation(
      duplicates: duplicates,
      incomplete: incomplete,
      invalidGrades: invalidGrades,
    );
  }
}
