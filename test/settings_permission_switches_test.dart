import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/core/locale/locale_cubit.dart';
import 'package:trajectory/core/notifications/notification_service.dart';
import 'package:trajectory/core/notifications/overlay_opt_in.dart';
import 'package:trajectory/core/notifications/reminder_gateway.dart';
import 'package:trajectory/core/theme/theme_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/Settings/presentation/views/widgets/settings_list.dart';
import 'package:trajectory/features/Settings/presentation/views/widgets/settings_list_item.dart';

class _FakeReminderGateway implements ReminderGateway {
  _FakeReminderGateway({this.granted = true});
  bool granted;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermissions() async => granted;

  @override
  Future<void> scheduleDailyReminder({
    required int id,
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) async {}

  @override
  Future<void> cancelAll() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Finder notificationsSwitch() => find.descendant(
    of: find.widgetWithIcon(SettingsListItem, Icons.notifications_outlined),
    matching: find.byType(Switch),
  );
  Finder overlaySwitch() => find.descendant(
    of: find.widgetWithIcon(
      SettingsListItem,
      Icons.picture_in_picture_alt_outlined,
    ),
    matching: find.byType(Switch),
  );

  // Database work only completes on the real event loop, never inside the
  // widget test's fake zone.
  Future<void> pumpSettings(
    WidgetTester tester, {
    OverlayOptIn? overlayOptIn,
  }) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
            BlocProvider<LocaleCubit>(create: (_) => LocaleCubit()),
            BlocProvider<DailyActionCubit>(create: (_) => DailyActionCubit()),
          ],
          child: MaterialApp(
            home: Scaffold(body: SettingsList(overlayOptIn: overlayOptIn)),
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();
  }

  testWidgets('notifications switch shows off while Android refuses', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    notificationService = NotificationService(
      _FakeReminderGateway(granted: false),
      permissionCheck: () async => false,
    );
    await pumpSettings(tester);

    expect(tester.widget<Switch>(notificationsSwitch()).value, isFalse);
    // The reminder itself stays on, so it starts as soon as Android allows it.
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('notificationsEnabled'), isNot(false));
    // No added notice line: the screen stays exactly as it was.
    expect(
      find.textContaining('Android has not allowed notifications'),
      findsNothing,
    );

    await tester.tap(notificationsSwitch());
    await tester.pumpAndSettle();

    expect(tester.widget<Switch>(notificationsSwitch()).value, isFalse);
  });

  testWidgets('granting notifications later turns the reminder switch on', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    var allowed = false;
    notificationService = NotificationService(
      _FakeReminderGateway(),
      permissionCheck: () async => allowed,
    );
    await pumpSettings(tester);
    expect(tester.widget<Switch>(notificationsSwitch()).value, isFalse);

    allowed = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(tester.widget<Switch>(notificationsSwitch()).value, isTrue);
  });

  testWidgets('popup switch stays off until Android allows the overlay', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final writes = <bool>[];
    final optIn = OverlayOptIn(
      read: () async => (allowed: false, enabled: false),
      write: (value) async => writes.add(value),
      openSettings: () async {},
    );
    await pumpSettings(tester, overlayOptIn: optIn);
    expect(tester.widget<Switch>(overlaySwitch()).value, isFalse);

    await tester.tap(overlaySwitch());
    await tester.pumpAndSettle();

    expect(tester.widget<Switch>(overlaySwitch()).value, isFalse);
    expect(writes, isNot(contains(true)));
  });

  testWidgets('popup switch turns on once the overlay permission is granted', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    var allowed = false;
    var stored = false;
    final optIn = OverlayOptIn(
      read: () async => (allowed: allowed, enabled: stored),
      write: (value) async => stored = value,
      openSettings: () async {},
    );
    await pumpSettings(tester, overlayOptIn: optIn);
    expect(tester.widget<Switch>(overlaySwitch()).value, isFalse);

    await tester.tap(overlaySwitch());
    await tester.pumpAndSettle();
    expect(stored, isFalse);

    allowed = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(stored, isTrue);
    expect(tester.widget<Switch>(overlaySwitch()).value, isTrue);
  });
}
