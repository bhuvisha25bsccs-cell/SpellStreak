import 'package:flutter/services.dart';

import '../domain/notification_preferences.dart';

class NotificationService {
  static const _channel = MethodChannel('spellstreak.notifications');

  static Future<bool> requestPermission() async {
    final granted = await _channel.invokeMethod<bool>('requestPermission');
    return granted ?? false;
  }

  static Future<void> sync(NotificationPreferences preferences) async {
    await _channel.invokeMethod<void>('sync', preferences.toJson());
  }

  static Future<void> setUnfinishedChallenge(bool unfinished) async {
    await _channel.invokeMethod<void>('setUnfinishedChallenge', {
      'unfinished': unfinished,
    });
  }

  static Future<void> showAchievement() async {
    await _channel.invokeMethod<void>('showAchievement');
  }
}
