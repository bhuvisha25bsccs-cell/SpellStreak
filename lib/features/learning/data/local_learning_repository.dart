import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../auth/domain/auth_account.dart';
import '../../practice/domain/entities/practice_result.dart';
import '../domain/learning_progress.dart';
import '../domain/learning_repository.dart';

class LocalLearningRepository implements LearningRepository {
  LocalLearningRepository({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(encryptedSharedPreferences: true),
          );

  static const _progressKey = 'spellstreak.learning_progress.v1';
  static const _resultsKey = 'spellstreak.practice_results.v1';
  final FlutterSecureStorage _storage;

  @override
  Future<LearningProgress> loadProgress(AuthAccount child) async {
    if (!child.isChild) return const LearningProgress();
    final raw = await _storage.read(key: _progressKey);
    if (raw == null || raw.isEmpty) return const LearningProgress();
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final accountProgress = decoded[child.id] as Map<String, dynamic>?;
    return accountProgress == null
        ? const LearningProgress()
        : LearningProgress.fromJson(accountProgress);
  }

  @override
  Future<void> savePracticeResult({
    required AuthAccount child,
    required PracticeResult result,
  }) async {
    if (!child.isChild) {
      throw ArgumentError.value(
        child.role,
        'child.role',
        'Only a child account can save practice results.',
      );
    }
    final progress = await loadProgress(child);
    final difficultWords = [...progress.difficultWords];
    if (!result.correct &&
        !difficultWords.contains(result.word.toLowerCase())) {
      difficultWords.add(result.word.toLowerCase());
    }
    final achievements = [...progress.achievements];
    if (result.correct && !achievements.contains('First correct word')) {
      achievements.add('First correct word');
    }
    final updatedProgress = LearningProgress(
      streak: progress.streak,
      stars: progress.stars + (result.correct ? 1 : 0),
      wordsLearned: progress.wordsLearned + (result.correct ? 1 : 0),
      dailyCompleted: progress.dailyCompleted + (result.correct ? 1 : 0),
      achievements: achievements,
      difficultWords: difficultWords,
    );
    await _writeProgress(child.id, updatedProgress);
    await _appendResult(child.id, result);
  }

  Future<void> _writeProgress(
    String accountId,
    LearningProgress progress,
  ) async {
    final raw = await _storage.read(key: _progressKey);
    final decoded = raw == null || raw.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(raw) as Map<String, dynamic>;
    decoded[accountId] = progress.toJson();
    await _storage.write(key: _progressKey, value: jsonEncode(decoded));
  }

  Future<void> _appendResult(String accountId, PracticeResult result) async {
    final raw = await _storage.read(key: _resultsKey);
    final decoded = raw == null || raw.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(raw) as Map<String, dynamic>;
    final accountResults = (decoded[accountId] as List<dynamic>? ?? const [])
        .map((value) => value as Map<String, dynamic>)
        .toList();
    accountResults.add(result.toJson());
    decoded[accountId] = accountResults;
    await _storage.write(key: _resultsKey, value: jsonEncode(decoded));
  }
}
