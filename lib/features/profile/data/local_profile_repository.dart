import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../auth/domain/auth_account.dart';
import '../../auth/domain/auth_service.dart';
import '../domain/child_profile.dart';
import '../domain/profile_repository.dart';

class LocalProfileRepository implements ProfileRepository {
  LocalProfileRepository({
    required AuthService authService,
    FlutterSecureStorage? storage,
  }) : _authService = authService,
       _storage =
           storage ??
           const FlutterSecureStorage(
             aOptions: AndroidOptions(encryptedSharedPreferences: true),
           );

  static const _profilesKey = 'spellstreak.child_profiles.v1';

  final AuthService _authService;
  final FlutterSecureStorage _storage;

  @override
  Future<List<AuthAccount>> linkedChildren(AuthAccount guardian) async {
    if (!guardian.isGuardian) {
      throw const ProfilePermissionException(
        'Only a parent or guardian can manage linked children.',
      );
    }
    return _authService.linkedChildren(guardian.id);
  }

  @override
  Future<ChildProfile> loadProfile({
    required AuthAccount requester,
    required String targetAccountId,
  }) async {
    final target = await _authorizedTarget(requester, targetAccountId);
    final profiles = await _readProfiles();
    return profiles[targetAccountId] ??
        ChildProfile(
          accountId: targetAccountId,
          name: target.name,
          avatar: 'smile',
          details: '',
          grade: 1,
          focus: LearningFocus.mixed,
          difficulty: LearningDifficulty.easy,
          dailyGoal: 5,
        );
  }

  @override
  Future<void> saveProfile({
    required AuthAccount requester,
    required ChildProfile profile,
  }) async {
    await _authorizedTarget(requester, profile.accountId);
    final profiles = await _readProfiles();
    profiles[profile.accountId] = profile;
    await _storage.write(
      key: _profilesKey,
      value: jsonEncode({
        for (final entry in profiles.entries) entry.key: entry.value.toJson(),
      }),
    );
  }

  Future<AuthAccount> _authorizedTarget(
    AuthAccount requester,
    String targetAccountId,
  ) async {
    if (requester.isChild) {
      if (requester.id != targetAccountId) {
        throw const ProfilePermissionException(
          'A child can edit only their own profile.',
        );
      }
      return requester;
    }
    if (!requester.isGuardian) {
      throw const ProfilePermissionException('Account role is not allowed.');
    }
    AuthAccount? target;
    for (final account in await _authService.linkedChildren(requester.id)) {
      if (account.id == targetAccountId) {
        target = account;
        break;
      }
    }
    if (target == null) {
      throw const ProfilePermissionException(
        'This child is not linked to your guardian account.',
      );
    }
    return target;
  }

  Future<Map<String, ChildProfile>> _readProfiles() async {
    final raw = await _storage.read(key: _profilesKey);
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return {
      for (final entry in decoded.entries)
        entry.key: ChildProfile.fromJson(entry.value as Map<String, dynamic>),
    };
  }
}
