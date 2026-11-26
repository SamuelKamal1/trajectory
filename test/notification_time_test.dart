import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trajectory/core/notifications/notification_service.dart';
import 'package:trajectory/core/notifications/reminder_gateway.dart';

class FakeReminderGateway implements ReminderGateway {
  int scheduleCalls = 0;
  int cancelCalls = 0;
  int permissionRequests = 0;
  int? scheduledHour;
  int? scheduledMinute;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermissions() async {
    permissionRequests++;
    return true;
  }

  @override
  Future<void> scheduleDailyReminder({
    required int id,
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) async {
    scheduleCalls++;
    scheduledHour = hour;
    scheduledMinute = minute;
  }

  @override
  Future<void> cancelAll() async {
    cancelCalls++;
  }
}

// Added with the configurable reminder time feature.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('applyTime persists the time and reschedules when enabled', () async {
    SharedPreferences.setMockInitialValues({'notificationsEnabled': true});
    final gateway = FakeReminderGateway();
    final service = NotificationService(gateway);

    await service.applyTime(21, 30);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt(NotificationService.reminderHourPreferenceKey), 21);
    expect(prefs.getInt(NotificationService.reminderMinutePreferenceKey), 30);
    expect(gateway.scheduleCalls, 1);
    expect(gateway.scheduledHour, 21);
    expect(gateway.scheduledMinute, 30);
  });

  test('applyTime stores the time without scheduling when disabled', () async {
    SharedPreferences.setMockInitialValues({'notificationsEnabled': false});
    final gateway = FakeReminderGateway();
    final service = NotificationService(gateway);

    await service.applyTime(7, 15);

    expect(gateway.scheduleCalls, 0);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt(NotificationService.reminderHourPreferenceKey), 7);
  });

  test('syncOnLaunch schedules at the stored custom time', () async {
    SharedPreferences.setMockInitialValues({
      'notificationsEnabled': true,
      'reminderHour': 18,
      'reminderMinute': 45,
    });
    final gateway = FakeReminderGateway();
    final service = NotificationService(gateway);

    await service.syncOnLaunch();

    expect(gateway.scheduledHour, 18);
    expect(gateway.scheduledMinute, 45);
  });

  test('reminderTime falls back to the 9 AM default', () async {
    SharedPreferences.setMockInitialValues({});
    final service = NotificationService(FakeReminderGateway());

    final time = await service.reminderTime();

    expect(time.hour, NotificationService.defaultReminderHour);
    expect(time.minute, NotificationService.defaultReminderMinute);
  });
}
