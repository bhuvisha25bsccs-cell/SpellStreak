enum WordDifficulty { easy, medium, challenge }

class PracticeWord {
  const PracticeWord({
    required this.word,
    required this.hint,
    required this.meaning,
    required this.exampleSentence,
    required this.category,
    required this.grade,
    required this.difficulty,
  });

  final String word;
  final String hint;
  final String meaning;
  final String exampleSentence;
  final String category;
  final int grade;
  final WordDifficulty difficulty;

  bool get isComplete =>
      word.trim().isNotEmpty &&
      hint.trim().isNotEmpty &&
      meaning.trim().isNotEmpty &&
      exampleSentence.trim().isNotEmpty &&
      category.trim().isNotEmpty &&
      grade >= 1 &&
      grade <= 10;

  bool isSpelledAs(String answer) =>
      answer.trim().toLowerCase() == word.toLowerCase();
}
