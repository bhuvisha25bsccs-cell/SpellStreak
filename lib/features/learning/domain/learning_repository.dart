import '../../auth/domain/auth_account.dart';
import 'learning_progress.dart';

abstract interface class LearningRepository {
  Future<LearningProgress> loadProgress(AuthAccount child);
}
