import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../auth/domain/auth_account.dart';
import '../../auth/domain/auth_service.dart';
import '../domain/notification_preference_repository.dart';
import '../domain/notification_preferences.dart';

class LocalNotificationPreferenceRepository
    implements NotificationPreferenceRepository {
  LocalNotificationPreferenceRepository({
    required AuthService authService,
    FlutterSecureStorage? storage,
  }) : _authService = authService,
       _storage =
           storage ??
           const FlutterSecureStorage(
             aOptions: AndroidOptions(encryptedSharedPreferences: true),
           );

  static const _preferencesKey = 'spellstreak.notification_preferences.v1';
  final AuthService _authService;
  final FlutterSecureStorage _storage;

  @override
  Future<NotificationPreferences> loadForChild({
    required AuthAccount requester,
    required String targetChildId,
  }) async {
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
    final all = await _readAll();
    return all[targetChildId] ?? const NotificationPreferences();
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
    final linked = await _authService.linkedChildren(guardian.id);
    if (!linked.any((child) => child.id == targetChildId)) {
      throw const NotificationPermissionException(
        'This child is not linked to your guardian account.',
      );
    }
    final all = await _readAll();
    all[targetChildId] = preferences;
    await _storage.write(
      key: _preferencesKey,
      value: jsonEncode({
        for (final entry in all.entries) entry.key: entry.value.toJson(),
      }),
    );
  }

  @override
  Future<Map<String, NotificationPreferences>> linkedPreferences(
    AuthAccount guardian,
  ) async {
    if (!guardian.isGuardian) return {};
    final linked = await _authService.linkedChildren(guardian.id);
    final all = await _readAll();
    return {
      for (final child in linked)
        child.id: all[child.id] ?? const NotificationPreferences(),
    };
  }

  Future<Map<String, NotificationPreferences>> _readAll() async {
    final raw = await _storage.read(key: _preferencesKey);
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return {
      for (final entry in decoded.entries)
        entry.key: NotificationPreferences.fromJson(
          entry.value as Map<String, dynamic>,
        ),
    };
  }
}
