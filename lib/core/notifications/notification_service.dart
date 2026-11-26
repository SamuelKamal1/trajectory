import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'local_reminder_gateway.dart';
import 'goal_reminder_bridge.dart';
import 'dart:io';
import 'reminder_gateway.dart';

/// Schedules and cancels the app's daily reminder, gated by the
/// notifications switch in Settings.
enum ReminderStatus {
  unchecked,
  off,
  scheduled,
  permissionDenied,
  failed,
  unavailable,
}

class NotificationService {
  final ValueNotifier<ReminderStatus> status = ValueNotifier(
    ReminderStatus.unchecked,
  );
  NotificationService(
    this._gateway, {
    Future<SharedPreferences> Function()? preferences,
  }) : _preferences = preferences ?? SharedPreferences.getInstance;

  final ReminderGateway _gateway;
  final Future<SharedPreferences> Function() _preferences;

  /// Same key the settings screen reads and writes.
  static const String enabledPreferenceKey = 'notificationsEnabled';

  /// Keys the settings screen uses for the user-chosen reminder time.
  static const String reminderHourPreferenceKey = 'reminderHour';
  static const String reminderMinutePreferenceKey = 'reminderMinute';

  static const int reminderId = 1001;

  /// Default reminder time, used until the user picks another one in
  /// Settings.
  static const int defaultReminderHour = 9;
  static const int defaultReminderMinute = 0;

  static const String reminderTitle = "Time for today's actions";
  static const String reminderBody =
      'Open Trajectory and keep your goals on track.';

  /// Reconciles the scheduled reminder with the stored preference. Call once
  /// at app launch so the reminder survives reboots and preference changes
  /// made in earlier sessions.
  Future<void> syncOnLaunch() async {
    final prefs = await _preferences();
    if (prefs.getBool(enabledPreferenceKey) ?? true) {
      await _schedule(prefs);
    } else {
      await _cancel();
    }
  }

  Future<bool> requestUserPermission() => _gateway.requestPermissions();

  /// Turns the daily reminder on or off.
  Future<void> applyEnabled(bool enabled) async {
    if (!enabled) {
      await _cancel();
      return;
    }
    if (_gateway is LocalReminderGateway) await _gateway.requestPermissions();
    final prefs = await _preferences();
    await _schedule(prefs);
  }

  /// Persists the user-chosen reminder time and reschedules the reminder
  /// when notifications are enabled.
  Future<void> applyTime(int hour, int minute) async {
    final prefs = await _preferences();
    await prefs.setInt(reminderHourPreferenceKey, hour);
    await prefs.setInt(reminderMinutePreferenceKey, minute);
    if (prefs.getBool(enabledPreferenceKey) ?? true) {
      await _schedule(prefs);
    }
  }

  /// The stored reminder time, or the 9:00 AM default when none was chosen.
  Future<({int hour, int minute})> reminderTime() async {
    final prefs = await _preferences();
    return (
      hour: prefs.getInt(reminderHourPreferenceKey) ?? defaultReminderHour,
      minute:
          prefs.getInt(reminderMinutePreferenceKey) ?? defaultReminderMinute,
    );
  }

  Future<void> applyWindow(int start, int end, int interval) async {
    if (start < 0 ||
        end > 1439 ||
        end < start ||
        interval < 15 ||
        interval > 1440) {
      throw ArgumentError('Invalid reminder window');
    }
    final p = await _preferences();
    await p.setInt(reminderHourPreferenceKey, start ~/ 60);
    await p.setInt(reminderMinutePreferenceKey, start % 60);
    await p.setInt('reminderEndMinutes', end);
    await p.setInt('reminderIntervalMinutes', interval);
    if (p.getBool(enabledPreferenceKey) ?? true) await _schedule(p);
  }

  Future<void> _cancel() async {
    try {
      await _gateway.cancelAll();
      if (_gateway is LocalReminderGateway && Platform.isAndroid) {
        await GoalReminderBridge.configure(false);
      }
      status.value = ReminderStatus.off;
    } catch (_) {
      status.value = ReminderStatus.failed;
    }
  }

  Future<void> _schedule(SharedPreferences prefs) async {
    try {
      if (!await (_gateway is LocalReminderGateway
          ? _gateway.permissionsGranted()
          : _gateway.requestPermissions())) {
        if (_gateway is LocalReminderGateway && Platform.isAndroid) {
          await GoalReminderBridge.configure(false);
        }
        try {
          await _gateway.cancelAll();
        } catch (_) {}
        status.value = ReminderStatus.permissionDenied;
        return;
      }
      if (_gateway is LocalReminderGateway && Platform.isAndroid) {
        await _gateway.cancelAll();
        await GoalReminderBridge.configure(true);
      } else {
        await _gateway.scheduleDailyReminder(
          id: reminderId,
          hour: prefs.getInt(reminderHourPreferenceKey) ?? defaultReminderHour,
          minute:
              prefs.getInt(reminderMinutePreferenceKey) ??
              defaultReminderMinute,
          title: reminderTitle,
          body: reminderBody,
        );
      }
      status.value = ReminderStatus.scheduled;
    } on UnsupportedError {
      status.value = ReminderStatus.unavailable;
    } catch (_) {
      status.value = ReminderStatus.failed;
    }
  }
}

NotificationService _instance = NotificationService(LocalReminderGateway());
NotificationService get notificationService => _instance;
@visibleForTesting
set notificationService(NotificationService service) => _instance = service;
