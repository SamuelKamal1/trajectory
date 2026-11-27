import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trajectory/core/locale/locale_cubit.dart';
import 'package:trajectory/core/theme/theme_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/views/widgets/daily_actions_body.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/domain/models/daily_action_status.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/core/locale/localization_delegates.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('saving a daily-minutes budget does not throw', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final path = '/tmp/budget-${DateTime.now().microsecondsSinceEpoch}.db';
    final db = GoalDatabase(databasePath: path);
    final gr = SqliteGoalRepository(database: db);
    final ar = SqliteDailyActionRepository(database: db);
    final gc = GoalCubit(repository: gr, actionRepository: ar);
    final ac = DailyActionCubit(goalRepository: gr, actionRepository: ar);
    addTearDown(() async {
      await gc.close();
      await ac.close();
      await db.close();
      if (File(path).existsSync()) File(path).deleteSync();
    });

    await tester.runAsync(() async {
      await gc.addGoal(
        Goal(
          id: 'read',
          title: 'Read',
          type: GoalType.quantitative,
          startDate: today,
          deadline: today.add(const Duration(days: 2)),
          targetValue: 6,
          unit: 'pages',
          minutesPerUnit: 30,
          priority: 1,
        ),
      );
      await gc.addGoal(
        Goal(
          id: 'low',
          title: 'Review',
          type: GoalType.quantitative,
          startDate: today,
          deadline: today.add(const Duration(days: 5)),
          targetValue: 12,
          unit: 'pages',
          minutesPerUnit: 30,
          priority: 9,
        ),
      );
      await gc.loadGoals();
      await ac.loadToday();
      // The panel writes through the default database; the cubit reads the
      // budget through its own repository. On device both are one database,
      // so mirror the value the dialog is about to save.
      final sql = await db.database;
      await sql.insert('app_settings', {
        'key': 'daily_minutes',
        'value': '90',
      });
    });

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
          BlocProvider<LocaleCubit>(create: (_) => LocaleCubit()),
          BlocProvider<GoalCubit>.value(value: gc),
          BlocProvider<DailyActionCubit>.value(value: ac),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: LocaleCubit.supported,
          localizationsDelegates: appLocalizationsDelegates,
          home: const Scaffold(body: DailyActionsBody()),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.runAsync(() async {
      // Expand the workload panel and open the budget dialog.
      await tester.tap(find.text('وقت اليوم والأولويات'));
      await tester.pump(const Duration(milliseconds: 500));
      final editButton = find.byIcon(Icons.edit_outlined);
      // ignore: avoid_print
      // debug print removed
      // The behind-schedule notice above makes the body taller, so the
      // button starts below the lazy ListView's built range; bring it
      // on screen and let every expand/scroll animation finish before
      // tapping.
      await tester.ensureVisible(editButton);
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      await tester.ensureVisible(editButton);
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      await tester.tap(editButton, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 500));
      // ignore: avoid_print
      
      expect(find.byType(TextFormField), findsOneWidget);

      await tester.showKeyboard(find.byType(TextFormField));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.enterText(find.byType(TextFormField), '90');
      await tester.tap(find.widgetWithText(FilledButton, 'حفظ التغييرات'));
      // Pump through the dialog exit animation.
      for (var i = 0; i < 10; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 30));
        await tester.pump(const Duration(milliseconds: 50));
        final error = tester.takeException();
        if (error != null) {
          fail('threw after saving budget: $error');
        }
      }
    });
    final error = tester.takeException();
    if (error != null) {
      fail('threw after dialog closed: $error');
    }

    // The value is persisted and reflected in the panel.
    await tester.runAsync(() async {
      // The panel writes through the default database, as on device.
      final sql = await GoalDatabase().database;
      final rows = await sql.query(
        'app_settings',
        where: 'key = ?',
        whereArgs: ['daily_minutes'],
      );
      expect(rows.single['value'], '90');
      await sql.delete(
        'app_settings',
        where: 'key = ?',
        whereArgs: ['daily_minutes'],
      );
    });
    await tester.pump();
    expect(find.textContaining('90'), findsWidgets);

    // Saving the budget rebalances Today immediately (no manual refresh):
    // today starts at 120 known minutes, so only the 30-minute excess of
    // the lowest-priority goal moves off today.
    await tester.runAsync(() async {
      final lowToday = (await ar.getForDate(today))
          .where((a) =>
              a.goalId == 'low' && a.status == DailyActionStatus.planned)
          .fold<double>(0, (sum, a) => sum + a.plannedValue);
      expect(lowToday, 1,
          reason: 'one page of the low-priority goal stays on today');
      final lowTomorrow = (await ar.getForDate(
        today.add(const Duration(days: 1)),
      ))
          .where((a) =>
              a.goalId == 'low' && a.status == DailyActionStatus.planned)
          .toList();
      expect(lowTomorrow, isNotEmpty,
          reason: 'the excess reappears on the next day with room');
      final lowTotal = (await ar.getForGoal('low'))
          .where((a) => a.status == DailyActionStatus.planned)
          .fold<double>(0, (sum, a) => sum + a.plannedValue);
      expect(lowTotal, 12, reason: 'no work lost in the rebalance');
      final readToday = (await ar.getForDate(today))
          .where((a) =>
              a.goalId == 'read' && a.status == DailyActionStatus.planned)
          .fold<double>(0, (sum, a) => sum + a.plannedValue);
      expect(readToday, 2,
          reason: 'the higher-priority goal is untouched');
    });
  });
}
