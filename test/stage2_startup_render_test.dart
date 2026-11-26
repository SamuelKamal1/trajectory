import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/main.dart';
import 'package:trajectory/features/OnBoarding/presentation/manager/onboarding_prefs.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('full app startup with over-budget conflict data', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboardingSeen': true});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const reminderChannel = MethodChannel('trajectory/goal_reminders');
    const flnChannel = MethodChannel('dexterous.com/flutter/local_notifications');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(reminderChannel, (call) async {
          if (call.method == 'permissionNeeds') {
            return <String, dynamic>{'notifications': false, 'exact': false};
          }
          return null;
        });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(flnChannel, (call) async => null);

    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    // The app constructs its cubits with the default database path, so
    // seed through a default GoalDatabase too (same file).
    final db = GoalDatabase();
    final gr = SqliteGoalRepository(database: db);
    addTearDown(() async {
      final sql = await db.database;
      await sql.delete('daily_actions');
      await sql.delete('goals');
      await sql.rawDelete(
        "DELETE FROM app_settings WHERE key IN ('daily_minutes','priority_scheduling')",
      );
      await db.close();
    });

    Goal goal(String id, int priority) => Goal(
      id: id,
      title: id,
      type: GoalType.quantitative,
      startDate: today,
      deadline: today.add(const Duration(days: 1)),
      targetValue: 4,
      unit: 'pages',
      minutesPerUnit: 30,
      priority: priority,
    );

    await tester.runAsync(() async {
      await gr.saveGoal(goal('high', 1));
      await gr.saveGoal(goal('low', 9));
      final sql = await db.database;
      await sql.rawInsert(
        "INSERT OR REPLACE INTO app_settings(key,value) VALUES('daily_minutes','60')",
      );
      await initializeDateFormatting('ar');
      await OnboardingPrefs.init();
    });

    await tester.pumpWidget(const TrajectoryApp());
    // Advance fake time past the splash's 3 second delay.
    await tester.pump(const Duration(seconds: 4));
    await tester.runAsync(() async {
      // Let real IO (image decode, database) finish between frames.
      for (var i = 0; i < 10; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await tester.pump();
        final error = tester.takeException();
        if (error != null) {
          fail('startup threw at pump $i: $error');
        }
      }
    });
    await tester.pump(const Duration(seconds: 2));
    final error = tester.takeException();
    if (error != null) {
      fail('startup threw after settle: $error');
    }
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}
