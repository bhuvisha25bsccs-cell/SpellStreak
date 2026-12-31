import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../auth/domain/auth_account.dart';
import '../../learning/domain/learning_repository.dart';
import '../../practice/data/repositories/local_practice_repository.dart';
import '../../practice/domain/entities/practice_result.dart';
import '../../practice/domain/repositories/practice_repository.dart';
import '../domain/daily_challenge.dart';
import '../domain/daily_challenge_repository.dart';

class LocalDailyChallengeRepository implements DailyChallengeRepository {
  LocalDailyChallengeRepository({
    required LearningRepository learningRepository,
    PracticeRepository? practiceRepository,
    FlutterSecureStorage? storage,
  }) : _learningRepository = learningRepository,
       _practiceRepository =
           practiceRepository ?? const LocalPracticeRepository(),
       _storage =
           storage ??
           const FlutterSecureStorage(
             aOptions: AndroidOptions(encryptedSharedPreferences: true),
           );

  static const _statusKey = 'spellstreak.daily_challenge_status.v1';
  static const _points = 5;
  final LearningRepository _learningRepository;
  final PracticeRepository _practiceRepository;
  final FlutterSecureStorage _storage;

  @override
  Future<DailyChallenge> loadChallenge({
    required AuthAccount child,
    required int grade,
  }) async {
    final date = _dateKey(DateTime.now());
    final words = _practiceRepository.wordsForGrade(grade);
    final seed = int.parse(date.replaceAll('-', ''));
    final word = words[(seed + grade) % words.length];
    return DailyChallenge(date: date, word: word, grade: grade);
  }

  @override
  Future<DailyChallengeStatus?> loadStatus(AuthAccount child) async {
    final raw = await _storage.read(key: _statusKey);
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final account = decoded[child.id] as Map<String, dynamic>?;
    return account == null ? null : DailyChallengeStatus.fromJson(account);
  }

  @override
  Future<DailyChallengeSaveResult> submit({
    required AuthAccount child,
    required PracticeResult result,
    required int grade,
  }) async {
    final challenge = await loadChallenge(child: child, grade: grade);
    final status = await loadStatus(child);
    if (status != null && status.date == challenge.date && status.completed) {
      return DailyChallengeSaveResult.duplicate;
    }
    await _learningRepository.saveDailyChallengeResult(
      child: child,
      result: result,
      points: _points,
      challengeDate: challenge.date,
    );
    if (!result.correct) return DailyChallengeSaveResult.incorrect;
    final progress = await _learningRepository.loadProgress(child);
    await _writeStatus(
      child.id,
      DailyChallengeStatus(
        date: challenge.date,
        word: challenge.word.word,
        completed: true,
        points: _points,
        streak: progress.streak,
      ),
    );
    return DailyChallengeSaveResult.correct;
  }

  Future<void> _writeStatus(
    String accountId,
    DailyChallengeStatus status,
  ) async {
    final raw = await _storage.read(key: _statusKey);
    final decoded = raw == null || raw.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(raw) as Map<String, dynamic>;
    decoded[accountId] = status.toJson();
    await _storage.write(key: _statusKey, value: jsonEncode(decoded));
  }

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
