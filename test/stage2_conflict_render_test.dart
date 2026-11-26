import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trajectory/core/locale/locale_cubit.dart';
import 'package:trajectory/core/theme/theme_cubit.dart';
import 'package:trajectory/l10n/app_localizations.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/views/widgets/daily_actions_body.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('daily actions body renders with schedule conflicts (sqlite)', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final path = '/tmp/repro-${DateTime.now().microsecondsSinceEpoch}.db';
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
      await gc.addGoal(goal('high', 1));
      await gc.addGoal(goal('low', 9));
      final sql = await db.database;
      await sql.rawInsert(
        "INSERT OR REPLACE INTO app_settings(key,value) VALUES('daily_minutes','60')",
      );
      await gc.loadGoals();
      await ac.loadToday();
    });
    expect(ac.state.scheduleConflicts, isNotEmpty);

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
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const Scaffold(body: DailyActionsBody()),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
