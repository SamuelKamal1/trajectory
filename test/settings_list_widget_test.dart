import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/core/locale/locale_cubit.dart';
import 'package:trajectory/core/theme/theme_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/core/app_version.dart';
import 'package:trajectory/features/Settings/presentation/views/widgets/settings_list.dart';
import 'package:trajectory/features/Settings/presentation/views/widgets/settings_list_item.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Finder notificationsSwitch() => find.descendant(
    of: find.widgetWithIcon(SettingsListItem, Icons.notifications_outlined),
    matching: find.byType(Switch),
  );
  Finder prioritySwitch() => find.descendant(
    of: find.widgetWithIcon(SettingsListItem, Icons.low_priority_rounded),
    matching: find.byType(Switch),
  );

  Future<void> pumpSettings(WidgetTester tester) async {
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
          BlocProvider<LocaleCubit>(create: (_) => LocaleCubit()),
          BlocProvider<DailyActionCubit>(create: (_) => DailyActionCubit()),
        ],
        child: const MaterialApp(home: Scaffold(body: SettingsList())),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('notifications switch reflects the stored preference', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'notificationsEnabled': false});
    await pumpSettings(tester);

    final switchWidget = tester.widget<Switch>(notificationsSwitch());
    expect(switchWidget.value, isFalse);
  });

  testWidgets('toggling the notifications switch persists the choice', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await pumpSettings(tester);

    expect(tester.widget<Switch>(notificationsSwitch()).value, isTrue);

    await tester.tap(notificationsSwitch());
    await tester.pumpAndSettle();

    expect(tester.widget<Switch>(notificationsSwitch()).value, isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('notificationsEnabled'), isFalse);

    // A fresh widget instance reads the persisted value back.
    await pumpSettings(tester);
    expect(tester.widget<Switch>(notificationsSwitch()).value, isFalse);
  });

  testWidgets('priority scheduling switch defaults on and persists off', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    // Database work only completes on the real event loop, never inside
    // the widget test's fake zone.
    await tester.runAsync(() async {
      final db = await GoalDatabase().database;
      await db.delete(
        'app_settings',
        where: 'key = ?',
        whereArgs: ['priority_scheduling'],
      );
    });
    // The flag is read from the goal database on real async, outside the
    // fake event loop: pump with real gaps so the read can land.
    await tester.runAsync(() async {
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
            BlocProvider<LocaleCubit>(create: (_) => LocaleCubit()),
            BlocProvider<DailyActionCubit>(create: (_) => DailyActionCubit()),
          ],
          child: const MaterialApp(home: Scaffold(body: SettingsList())),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();

    expect(tester.widget<Switch>(prioritySwitch()).value, isTrue);

    await tester.tap(prioritySwitch());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();

    expect(tester.widget<Switch>(prioritySwitch()).value, isFalse);
    await tester.runAsync(() async {
      final db = await GoalDatabase().database;
      final rows = await db.query(
        'app_settings',
        where: 'key = ?',
        whereArgs: ['priority_scheduling'],
      );
      expect(rows.single['value'], '0');
    });

    // A fresh widget instance reads the persisted value back.
    await tester.runAsync(() async {
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
            BlocProvider<LocaleCubit>(create: (_) => LocaleCubit()),
            BlocProvider<DailyActionCubit>(create: (_) => DailyActionCubit()),
          ],
          child: const MaterialApp(home: Scaffold(body: SettingsList())),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(prioritySwitch()).value, isFalse);
    await tester.runAsync(() async {
      final db = await GoalDatabase().database;
      await db.delete(
        'app_settings',
        where: 'key = ?',
        whereArgs: ['priority_scheduling'],
      );
    });
  });

  testWidgets('shows an About row with the app name and build at the bottom', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await pumpSettings(tester);

    expect(find.text('Trajectory'), findsOneWidget);
    expect(find.text(appVersionName), findsOneWidget);
    expect(find.text('$appVersionName+$appBuildNumber'), findsNothing);
    final items = tester
        .widgetList<SettingsListItem>(find.byType(SettingsListItem))
        .toList();
    expect(items.last.icon, Icons.info_outline);
  });
}
