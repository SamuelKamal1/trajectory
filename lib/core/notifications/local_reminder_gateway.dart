import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'reminder_gateway.dart';

/// [ReminderGateway] backed by flutter_local_notifications.
///
/// Only Android and iOS support scheduled local notifications through this
/// plugin. On any other platform (including Linux desktop and unit tests)
/// every method is a safe no-op.
class LocalReminderGateway implements ReminderGateway {
  LocalReminderGateway([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  bool get _supported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<void> _guard(Future<void> Function() action) async {
    if (!_supported) throw UnsupportedError('Notifications unavailable');
    try {
      await action();
    } on MissingPluginException {
      throw UnsupportedError('Notifications unavailable');
    } on PlatformException {
      rethrow;
    }
  }

  @override
  Future<void> initialize() => _guard(() async {
    if (_initialized) {
      return;
    }
    tz_data.initializeTimeZones();
    final timezoneName = (await FlutterTimezone.getLocalTimezone()).identifier;
    tz.setLocalLocation(tz.getLocation(timezoneName));
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('ic_stat_notify'),
      iOS: DarwinInitializationSettings(),
    );
    await _plugin.initialize(settings: settings);
    _initialized = true;
  });

  /// Passive status for background sync. Never opens a runtime prompt.
  Future<bool> permissionsGranted() async {
    await initialize();
    if (Platform.isAndroid) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.areNotificationsEnabled() ??
          false;
    }
    // iOS retains its existing permission workflow.
    return requestPermissions();
  }

  @override
  Future<bool> requestPermissions() async {
    await initialize();
    if (Platform.isAndroid) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await android?.requestNotificationsPermission();
      return await android?.areNotificationsEnabled() ?? false;
    }
    if (Platform.isIOS) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, badge: true, sound: true) ??
          false;
    }
    throw UnsupportedError('Notifications unavailable');
  }

  @override
  Future<void> scheduleDailyReminder({
    required int id,
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) => _guard(() async {
    await initialize();
    final timezoneName = (await FlutterTimezone.getLocalTimezone()).identifier;
    tz.setLocalLocation(tz.getLocation(timezoneName));
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduled,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_reminder',
          'Daily reminder',
          channelDescription: 'Reminds you about today\'s planned actions.',
          importance: Importance.defaultImportance,
          icon: 'ic_stat_notify',
          largeIcon: DrawableResourceAndroidBitmap('notification_large'),
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
    if (!(await _plugin.pendingNotificationRequests()).any(
      (request) => request.id == id,
    )) {
      throw StateError('Schedule was not retained');
    }
  });

  @override
  Future<void> cancelAll() => _guard(() async {
    await initialize();
    await _plugin.cancelAll();
  });
}
