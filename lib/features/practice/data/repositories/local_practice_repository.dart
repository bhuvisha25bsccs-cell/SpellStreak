import '../../domain/entities/practice_word.dart';
import '../../domain/repositories/practice_repository.dart';

class LocalPracticeRepository implements PracticeRepository {
  const LocalPracticeRepository();

  @override
  PracticeWord getDailyWord() =>
      const PracticeWord(word: 'bright', hint: 'Full of light or color.');
}
