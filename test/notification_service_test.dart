import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trajectory/core/notifications/notification_service.dart';
import 'package:trajectory/core/notifications/reminder_gateway.dart';

class FakeReminderGateway implements ReminderGateway {
  bool granted = true;
  bool fail = false;
  int scheduleCalls = 0;
  int cancelCalls = 0;
  int permissionRequests = 0;
  int? scheduledHour;
  int? scheduledMinute;
  int? scheduledId;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermissions() async {
    permissionRequests++;
    return granted;
  }

  @override
  Future<void> scheduleDailyReminder({
    required int id,
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) async {
    if (fail) throw StateError('schedule failed');
    scheduleCalls++;
    scheduledId = id;
    scheduledHour = hour;
    scheduledMinute = minute;
  }

  @override
  Future<void> cancelAll() async {
    cancelCalls++;
  }
}

void main() {
  test('custom window persists and off does not reschedule', () async {
    SharedPreferences.setMockInitialValues({'notificationsEnabled': false});
    final gateway = FakeReminderGateway();
    final service = NotificationService(gateway);
    await service.applyWindow(600, 1200, 60);
    final p = await SharedPreferences.getInstance();
    expect(p.getInt('reminderHour'), 10);
    expect(p.getInt('reminderEndMinutes'), 1200);
    expect(p.getInt('reminderIntervalMinutes'), 60);
    expect(gateway.scheduleCalls, 0);
    await expectLater(service.applyWindow(1200, 600, 120), throwsArgumentError);
  });

  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'enabling schedules the daily reminder and asks for permission',
    () async {
      SharedPreferences.setMockInitialValues({});
      final gateway = FakeReminderGateway();
      final service = NotificationService(gateway);

      await service.applyEnabled(true);

      expect(gateway.permissionRequests, 1);
      expect(gateway.scheduleCalls, 1);
      expect(gateway.scheduledId, NotificationService.reminderId);
      expect(gateway.scheduledHour, NotificationService.defaultReminderHour);
      expect(
        gateway.scheduledMinute,
        NotificationService.defaultReminderMinute,
      );
      expect(gateway.cancelCalls, 0);
    },
  );

  test('denied permission is not reported scheduled', () async {
    SharedPreferences.setMockInitialValues({});
    final g = FakeReminderGateway()..granted = false;
    final service = NotificationService(g);
    await service.applyEnabled(true);
    expect(service.status.value, ReminderStatus.permissionDenied);
    expect(g.scheduleCalls, 0);
  });
  test('scheduler failure is visible without crashing', () async {
    SharedPreferences.setMockInitialValues({});
    final g = FakeReminderGateway()..fail = true;
    final service = NotificationService(g);
    await service.applyEnabled(true);
    expect(service.status.value, ReminderStatus.failed);
  });
  test(
    'unsupported notification platform remains visible and usable',
    () async {
      SharedPreferences.setMockInitialValues({});
      final service = NotificationService(UnsupportedReminderGateway());
      await service.syncOnLaunch();
      expect(service.status.value, ReminderStatus.unavailable);
    },
  );
  test('disabling cancels the scheduled reminder', () async {
    final gateway = FakeReminderGateway();
    final service = NotificationService(gateway);

    await service.applyEnabled(false);

    expect(gateway.cancelCalls, 1);
    expect(gateway.scheduleCalls, 0);
    expect(gateway.permissionRequests, 0);
  });

  test('syncOnLaunch schedules when the stored preference is on', () async {
    SharedPreferences.setMockInitialValues({'notificationsEnabled': true});
    final gateway = FakeReminderGateway();
    final service = NotificationService(gateway);

    await service.syncOnLaunch();

    expect(gateway.scheduleCalls, 1);
    expect(gateway.cancelCalls, 0);
  });

  test('syncOnLaunch cancels when the stored preference is off', () async {
    SharedPreferences.setMockInitialValues({'notificationsEnabled': false});
    final gateway = FakeReminderGateway();
    final service = NotificationService(gateway);

    await service.syncOnLaunch();

    expect(gateway.cancelCalls, 1);
    expect(gateway.scheduleCalls, 0);
  });

  test('syncOnLaunch defaults to enabled when nothing is stored', () async {
    SharedPreferences.setMockInitialValues({});
    final gateway = FakeReminderGateway();
    final service = NotificationService(gateway);

    await service.syncOnLaunch();

    expect(gateway.scheduleCalls, 1);
  });

  test('permissionGranted uses the injected check and never prompts', () async {
    SharedPreferences.setMockInitialValues({});
    final gateway = FakeReminderGateway();
    var checks = 0;
    final service = NotificationService(
      gateway,
      permissionCheck: () async {
        checks++;
        return false;
      },
    );

    expect(await service.permissionGranted(), isFalse);
    expect(checks, 1);
    expect(gateway.permissionRequests, 0);
  });

  test('applyEnabled reports whether the reminder really scheduled', () async {
    SharedPreferences.setMockInitialValues({});
    final gateway = FakeReminderGateway()..granted = false;
    final service = NotificationService(gateway);

    expect(await service.applyEnabled(true), isFalse);
    expect(service.status.value, ReminderStatus.permissionDenied);

    gateway.granted = true;
    expect(await service.applyEnabled(true), isTrue);
    expect(service.status.value, ReminderStatus.scheduled);
  });
}

class UnsupportedReminderGateway extends FakeReminderGateway {
  @override
  Future<bool> requestPermissions() async =>
      throw UnsupportedError('unavailable');
}
