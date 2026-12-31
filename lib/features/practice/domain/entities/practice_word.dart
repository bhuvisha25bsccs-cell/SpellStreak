class PracticeWord {
  const PracticeWord({required this.word, required this.hint});

  final String word;
  final String hint;

  bool isSpelledAs(String answer) =>
      answer.trim().toLowerCase() == word.toLowerCase();
}
