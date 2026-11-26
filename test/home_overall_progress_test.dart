import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trajectory/core/locale/locale_cubit.dart';
import 'package:trajectory/core/theme/theme_cubit.dart';
import 'package:trajectory/core/widgets/summary_box_widget.dart';
import 'package:trajectory/l10n/app_localizations.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/Home/presentation/views/widgets/home_body.dart';
import 'package:trajectory/features/Home/presentation/views/widgets/overall_text_widget.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('overall progress averages only active goals', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final path = '/tmp/home-prog-${DateTime.now().microsecondsSinceEpoch}.db';
    final db = GoalDatabase(databasePath: path);
    final gr = SqliteGoalRepository(database: db);
    final ar = SqliteDailyActionRepository(database: db);
    final gc = GoalCubit(repository: gr, actionRepository: ar);
    addTearDown(() async {
      await gc.close();
      await db.close();
      if (File(path).existsSync()) File(path).deleteSync();
    });

    await tester.runAsync(() async {
      await gr.saveGoal(
        Goal(
          id: 'active',
          title: 'Active',
          type: GoalType.quantitative,
          startDate: today,
          deadline: today.add(const Duration(days: 4)),
          targetValue: 4,
          currentValue: 2,
          unit: 'pages',
        ),
      );
      await gr.saveGoal(
        Goal(
          id: 'done',
          title: 'Done',
          type: GoalType.quantitative,
          startDate: today,
          deadline: today,
          targetValue: 2,
          currentValue: 2,
          unit: 'pages',
          status: GoalStatus.completed,
        ),
      );
      await gc.loadGoals();
    });

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
          BlocProvider<LocaleCubit>(create: (_) => LocaleCubit()),
          BlocProvider<GoalCubit>.value(value: gc),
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
          home: const Scaffold(body: HomeBody()),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);

    // 50% from the active goal alone; the completed goal's 100% must not
    // pull the average up.
    expect(tester.widget<SummaryBox>(find.byType(SummaryBox)).progress, 0.5);
  });

  testWidgets('a legacy archived goal becomes completed and is not counted on track', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final path = '/tmp/home-arch-${DateTime.now().microsecondsSinceEpoch}.db';
    final db = GoalDatabase(databasePath: path);
    final gr = SqliteGoalRepository(database: db);
    final ar = SqliteDailyActionRepository(database: db);
    final gc = GoalCubit(repository: gr, actionRepository: ar);
    addTearDown(() async {
      await gc.close();
      await db.close();
      if (File(path).existsSync()) File(path).deleteSync();
    });

    // Samuel's case: a fully done quantitative goal archived from the
    // old completion dialog. The retired 'archived' status loads as
    // active and the load normalization recompletes it, so it lands in
    // the Completed bucket, never in On Track.
    await tester.runAsync(() async {
      await gr.saveGoal(
        Goal(
          id: 'archived',
          title: 'Test',
          type: GoalType.quantitative,
          startDate: today,
          deadline: today,
          targetValue: 1,
          currentValue: 1,
          unit: 'pages',
        ),
      );
      await (await ar.database).update(
        'goals',
        {'status': 'archived'},
        where: 'id = ?',
        whereArgs: ['archived'],
      );
      await gc.loadGoals();
    });

    expect(gc.state.goals.single.status, GoalStatus.completed);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
          BlocProvider<LocaleCubit>(create: (_) => LocaleCubit()),
          BlocProvider<GoalCubit>.value(value: gc),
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
          home: const Scaffold(body: HomeBody()),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);

    final overall = tester.widget<OverallText>(find.byType(OverallText));
    expect(overall.onTrackCount, 0);
    expect(overall.atRiskCount, 0);
    expect(overall.offTrackCount, 0);
    expect(overall.completedCount, 1);

    final l10n = await AppLocalizations.delegate.load(const Locale('ar'));
    expect(find.text(l10n.noActiveGoals), findsOneWidget);
  });
}
