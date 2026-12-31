import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/domain/auth_account.dart';
import '../../auth/domain/auth_service.dart';
import '../domain/child_profile.dart';
import '../domain/profile_repository.dart';

class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository({
    required AuthService authService,
    SupabaseClient? client,
  }) : _authService = authService,
       _client = client ?? Supabase.instance.client;

  final AuthService _authService;
  final SupabaseClient _client;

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
    await _authorizedTarget(requester, targetAccountId);
    final row = await _client
        .from('child_profiles')
        .select()
        .eq('account_id', targetAccountId)
        .maybeSingle();
    if (row == null) {
      final target = await _targetAccount(requester, targetAccountId);
      return ChildProfile(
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
    return ChildProfile(
      accountId: row['account_id'] as String,
      name: row['name'] as String,
      avatar: row['avatar'] as String,
      details: row['details'] as String,
      grade: row['grade'] as int,
      focus: LearningFocus.values.byName(row['focus'] as String),
      difficulty: LearningDifficulty.values.byName(
        row['difficulty'] as String,
      ),
      dailyGoal: row['daily_goal'] as int,
    );
  }

  @override
  Future<void> saveProfile({
    required AuthAccount requester,
    required ChildProfile profile,
  }) async {
    await _authorizedTarget(requester, profile.accountId);
    await _client.from('child_profiles').upsert({
      'account_id': profile.accountId,
      'name': profile.name,
      'avatar': profile.avatar,
      'details': profile.details,
      'grade': profile.grade,
      'focus': profile.focus.name,
      'difficulty': profile.difficulty.name,
      'daily_goal': profile.dailyGoal,
    });
  }

  Future<void> _authorizedTarget(
    AuthAccount requester,
    String targetAccountId,
  ) async {
    if (requester.isChild && requester.id != targetAccountId) {
      throw const ProfilePermissionException(
        'A child can edit only their own profile.',
      );
    }
    if (requester.isGuardian) {
      final linked = await _authService.linkedChildren(requester.id);
      if (!linked.any((child) => child.id == targetAccountId)) {
        throw const ProfilePermissionException(
          'This child is not linked to your guardian account.',
        );
      }
    }
  }

  Future<AuthAccount> _targetAccount(
    AuthAccount requester,
    String targetAccountId,
  ) async {
    if (requester.isChild) return requester;
    final linked = await _authService.linkedChildren(requester.id);
    return linked.firstWhere((child) => child.id == targetAccountId);
  }
}
