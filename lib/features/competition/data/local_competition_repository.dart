import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../auth/domain/auth_account.dart';
import '../../practice/data/repositories/local_practice_repository.dart';
import '../../practice/domain/entities/practice_word.dart';
import '../../practice/domain/repositories/practice_repository.dart';
import '../../profile/domain/profile_repository.dart';
import '../domain/competition.dart';
import '../domain/competition_repository.dart';

class LocalCompetitionRepository implements CompetitionRepository {
  LocalCompetitionRepository({
    PracticeRepository? practiceRepository,
    ProfileRepository? profileRepository,
    FlutterSecureStorage? storage,
  }) : _practiceRepository =
           practiceRepository ?? const LocalPracticeRepository(),
       _profileRepository = profileRepository,
       _storage =
           storage ??
           const FlutterSecureStorage(
             aOptions: AndroidOptions(encryptedSharedPreferences: true),
           );

  static const _statusKey = 'spellstreak.competition_status.v1';
  static const _entriesKey = 'spellstreak.competition_entries.v1';
  static const _pointsPerCorrect = 10;

  final PracticeRepository _practiceRepository;
  final ProfileRepository? _profileRepository;
  final FlutterSecureStorage _storage;

  @override
  Future<DailyCompetition> loadCompetition({
    required AuthAccount child,
    required int grade,
  }) async {
    final date = _dateKey(DateTime.now());
    final words = _practiceRepository.wordsForGrade(grade);
    if (words.length < 5) {
      throw const CompetitionException(
        'This grade needs at least five complete words.',
      );
    }
    final seed = int.parse(date.replaceAll('-', '')) + grade;
    final selected = <PracticeWord>[];
    final selectedIndexes = <int>{};
    for (var index = 0; index < 5; index++) {
      var candidate = (seed + index * 7) % words.length;
      while (selectedIndexes.contains(candidate)) {
        candidate = (candidate + 1) % words.length;
      }
      selectedIndexes.add(candidate);
      selected.add(words[candidate]);
    }
    return DailyCompetition(date: date, grade: grade, words: selected);
  }

  @override
  Future<CompetitionStatus?> loadStatus({
    required AuthAccount child,
    required int grade,
  }) async {
    final date = _dateKey(DateTime.now());
    final raw = await _storage.read(key: _statusKey);
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final status = decoded['${child.id}:$grade'] as Map<String, dynamic>?;
    if (status == null) return null;
    final result = CompetitionStatus.fromJson(status);
    return result.date == date ? result : null;
  }

  @override
  Future<CompetitionSubmitResult> submit({
    required AuthAccount child,
    required int grade,
    required List<CompetitionAnswer> answers,
  }) async {
    if (!child.isChild) {
      throw const CompetitionException(
        'Only child accounts can enter a competition.',
      );
    }
    final competition = await loadCompetition(child: child, grade: grade);
    final existing = await loadStatus(child: child, grade: grade);
    if (existing != null && existing.completed) {
      return CompetitionSubmitResult.duplicate;
    }
    if (answers.length != competition.words.length) {
      throw const CompetitionException(
        'All competition words must be answered.',
      );
    }
    var verifiedScore = 0;
    for (var index = 0; index < competition.words.length; index++) {
      final expected = competition.words[index];
      final answer = answers[index];
      if (answer.word.toLowerCase() != expected.word.toLowerCase()) {
        throw const CompetitionException(
          'Competition answers do not match the current contest.',
        );
      }
      if (expected.isSpelledAs(answer.answer)) {
        verifiedScore += _pointsPerCorrect;
      }
    }
    final entries = await _readEntries(competition.date, grade);
    entries.removeWhere((entry) => entry.accountId == child.id);
    var displayName = child.name;
    var avatar = 'smile';
    if (_profileRepository != null) {
      try {
        final profile = await _profileRepository.loadProfile(
          requester: child,
          targetAccountId: child.id,
        );
        displayName = profile.name;
        avatar = profile.avatar;
      } on ProfilePermissionException {
        displayName = child.name;
        avatar = 'smile';
      }
    }
    entries.add(
      _CompetitionEntry(
        accountId: child.id,
        displayName: displayName,
        avatar: avatar,
        score: verifiedScore,
        completedAt: DateTime.now(),
      ),
    );
    entries.sort((a, b) => b.score.compareTo(a.score));
    await _writeEntries(competition.date, grade, entries);
    final rank = entries.indexWhere((entry) => entry.accountId == child.id) + 1;
    await _writeStatus(
      '${child.id}:$grade',
      CompetitionStatus(
        date: competition.date,
        grade: grade,
        completed: true,
        verifiedScore: verifiedScore,
        participantCount: entries.length,
        rank: rank,
      ),
    );
    return CompetitionSubmitResult.submitted;
  }

  @override
  Future<List<LeaderboardEntry>> loadLeaderboard({required int grade}) async {
    final date = _dateKey(DateTime.now());
    final entries = await _readEntries(date, grade);
    entries.sort((a, b) => b.score.compareTo(a.score));
    return [
      for (var index = 0; index < entries.length; index++)
        LeaderboardEntry(
          displayName: entries[index].displayName,
          avatar: entries[index].avatar,
          verifiedPoints: entries[index].score,
          rank: index + 1,
        ),
    ];
  }

  Future<List<_CompetitionEntry>> _readEntries(String date, int grade) async {
    final raw = await _storage.read(key: _entriesKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final entries = decoded['$date:$grade'] as List<dynamic>? ?? const [];
    return [
      for (final entry in entries)
        _CompetitionEntry.fromJson(entry as Map<String, dynamic>),
    ];
  }

  Future<void> _writeEntries(
    String date,
    int grade,
    List<_CompetitionEntry> entries,
  ) async {
    final raw = await _storage.read(key: _entriesKey);
    final decoded = raw == null || raw.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(raw) as Map<String, dynamic>;
    decoded['$date:$grade'] = [for (final entry in entries) entry.toJson()];
    await _storage.write(key: _entriesKey, value: jsonEncode(decoded));
  }

  Future<void> _writeStatus(String key, CompetitionStatus status) async {
    final raw = await _storage.read(key: _statusKey);
    final decoded = raw == null || raw.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(raw) as Map<String, dynamic>;
    decoded[key] = status.toJson();
    await _storage.write(key: _statusKey, value: jsonEncode(decoded));
  }

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

class _CompetitionEntry {
  const _CompetitionEntry({
    required this.accountId,
    required this.displayName,
    required this.avatar,
    required this.score,
    required this.completedAt,
  });

  final String accountId;
  final String displayName;
  final String avatar;
  final int score;
  final DateTime completedAt;

  Map<String, Object?> toJson() => {
    'accountId': accountId,
    'displayName': displayName,
    'avatar': avatar,
    'score': score,
    'completedAt': completedAt.toUtc().toIso8601String(),
  };

  factory _CompetitionEntry.fromJson(Map<String, dynamic> json) =>
      _CompetitionEntry(
        accountId: json['accountId'] as String,
        displayName:
            json['displayName'] as String? ??
            json['name'] as String? ??
            'Learner',
        avatar: json['avatar'] as String? ?? 'smile',
        score: json['score'] as int,
        completedAt: DateTime.parse(json['completedAt'] as String),
      );
}
