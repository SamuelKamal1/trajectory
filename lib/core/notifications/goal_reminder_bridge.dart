import 'dart:io';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Android checks the database afresh at every alert slot, even without Flutter.
class GoalReminderBridge {
  static const channel = MethodChannel('trajectory/goal_reminders');

  static ({bool allowed, bool enabled}) _status(Map<String, dynamic>? value) =>
      (allowed: value?['allowed'] == true, enabled: value?['enabled'] == true);

  static Future<({bool allowed, bool enabled})> overlayStatus() async {
    if (!Platform.isAndroid) return (allowed: false, enabled: false);
    final value = await channel.invokeMapMethod<String, dynamic>(
      'overlayStatus',
    );
    return _status(value);
  }

  /// Stores the popup opt-in. Android keeps it only while it actually allows
  /// the overlay, and returns the state it now holds.
  static Future<({bool allowed, bool enabled})> setOverlay(bool enabled) async {
    if (!Platform.isAndroid) return (allowed: false, enabled: false);
    final value = await channel.invokeMapMethod<String, dynamic>(
      'setOverlay',
      {'enabled': enabled},
    );
    return _status(value);
  }

  static Future<bool?> exactAllowed() async {
    if (!Platform.isAndroid) return null;
    return channel.invokeMethod<bool>('exactStatus');
  }

  static Future<void> openSettings(String kind) async {
    if (!Platform.isAndroid) throw UnsupportedError('Android settings only');
    await channel.invokeMethod('openSettings', {'kind': kind});
  }

  static Future<void> configure(bool enabled) async {
    if (!Platform.isAndroid) return;
    final p = await SharedPreferences.getInstance();
    await channel.invokeMethod('configure', {
      'enabled': enabled,
      'start':
          (p.getInt('reminderHour') ?? 9) * 60 +
          (p.getInt('reminderMinute') ?? 0),
      'end': p.getInt('reminderEndMinutes') ?? 1260,
      'interval': p.getInt('reminderIntervalMinutes') ?? 120,
      'arabic': (p.getString('locale') ?? Platform.localeName).startsWith('ar'),
    });
  }
}
