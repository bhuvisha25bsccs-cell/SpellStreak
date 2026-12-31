import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/domain/auth_account.dart';
import '../../auth/domain/auth_service.dart';
import '../domain/notification_preference_repository.dart';
import '../domain/notification_preferences.dart';

class SupabaseNotificationPreferenceRepository
    implements NotificationPreferenceRepository {
  SupabaseNotificationPreferenceRepository({
    required AuthService authService,
    SupabaseClient? client,
  }) : _authService = authService,
       _client = client ?? Supabase.instance.client;

  final AuthService _authService;
  final SupabaseClient _client;

  @override
  Future<NotificationPreferences> loadForChild({
    required AuthAccount requester,
    required String targetChildId,
  }) async {
    await _authorized(requester, targetChildId);
    final row = await _client
        .from('notification_preferences')
        .select()
        .eq('account_id', targetChildId)
        .maybeSingle();
    if (row == null) return const NotificationPreferences();
    return NotificationPreferences(
      dailyPractice: row['daily_practice'] as bool,
      unfinishedChallenge: row['unfinished_challenge'] as bool,
      streak: row['streak'] as bool,
      achievement: row['achievement'] as bool,
    );
  }

  @override
  Future<void> saveForChild({
    required AuthAccount guardian,
    required String targetChildId,
    required NotificationPreferences preferences,
  }) async {
    if (!guardian.isGuardian) {
      throw const NotificationPermissionException(
        'Only a parent or guardian can change notification preferences.',
      );
    }
    await _authorized(guardian, targetChildId);
    await _client.from('notification_preferences').upsert({
      'account_id': targetChildId,
      'daily_practice': preferences.dailyPractice,
      'unfinished_challenge': preferences.unfinishedChallenge,
      'streak': preferences.streak,
      'achievement': preferences.achievement,
    });
  }

  @override
  Future<Map<String, NotificationPreferences>> linkedPreferences(
    AuthAccount guardian,
  ) async {
    if (!guardian.isGuardian) return {};
    final linked = await _authService.linkedChildren(guardian.id);
    final result = <String, NotificationPreferences>{};
    for (final child in linked) {
      result[child.id] = await loadForChild(
        requester: guardian,
        targetChildId: child.id,
      );
    }
    return result;
  }

  Future<void> _authorized(
    AuthAccount requester,
    String targetChildId,
  ) async {
    if (requester.isChild && requester.id != targetChildId) {
      throw const NotificationPermissionException(
        'A child can view only their own notification preferences.',
      );
    }
    if (requester.isGuardian) {
      final linked = await _authService.linkedChildren(requester.id);
      if (!linked.any((child) => child.id == targetChildId)) {
        throw const NotificationPermissionException(
          'This child is not linked to your guardian account.',
        );
      }
    }
  }
}
