import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../auth/domain/auth_account.dart';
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
}
