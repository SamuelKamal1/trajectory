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
import 'package:trajectory/features/Goals/domain/models/daily_action_status.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('skipped rows of a completed goal offer no undo button', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final path = '/tmp/undo-vis-${DateTime.now().microsecondsSinceEpoch}.db';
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
      // Samuel's scenario: skip today's row, complete the rest of the plan,
      // the goal reaches its target and closes.
      await gc.addGoal(
        Goal(
          id: 'g',
          title: 'test',
          type: GoalType.quantitative,
          startDate: today,
          deadline: today.add(const Duration(days: 1)),
          targetValue: 2,
          unit: 'pages',
        ),
      );
      await ac.loadToday();
      final todayRow = ac.state.actions.firstWhere(
        (a) => a.actionDate == today,
        orElse: () => ac.state.actions.first,
      );
      await ac.skipAction(todayRow.id);
      expect(ac.state.errorMessage, isNull);
      // Completing a row replans the remaining ones and changes their
      // ids, so re-fetch before each completion.
      for (var i = 0; i < 2; i++) {
        final rows = (await ar.getForDate(today.add(const Duration(days: 1))))
            .where((a) => a.status == DailyActionStatus.planned)
            .toList();
        if (rows.isEmpty) break;
        await ac.completeAction(rows.first.id);
      }
      expect((await gr.getGoals()).single.status, GoalStatus.completed);
      await gc.loadGoals();
      // An older skip of another goal stays in the database as history but
      // must not clutter today's Skipped section.
      await gc.addGoal(
        Goal(
          id: 'old-goal',
          title: 'old-goal',
          type: GoalType.quantitative,
          startDate: today.subtract(const Duration(days: 2)),
          deadline: today.add(const Duration(days: 2)),
          targetValue: 4,
          unit: 'pages',
        ),
      );
      final oldRow = (await ar.getForDate(
        today.subtract(const Duration(days: 2)),
      )).first;
      await ar.setSkippedWithPlan(oldRow.id, undo: false);
      await gc.loadGoals();
      await ac.loadToday();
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

    await tester.runAsync(() async {
      await tester.tap(find.text('الإجراءات المتخطاة'));
      await tester.pump(const Duration(milliseconds: 500));
      // The skipped row is listed as history…
      final skippedSection = find.widgetWithText(
        ExpansionTile,
        'الإجراءات المتخطاة',
      );
      expect(
        find.descendant(of: skippedSection, matching: find.text('test')),
        findsWidgets,
      );
      // …but a completed goal cannot be replanned, so no undo is offered.
      expect(find.text('تراجع عن التخطي'), findsNothing);
      // A skip from a previous day is not listed again today.
      expect(
        find.descendant(of: skippedSection, matching: find.text('old-goal')),
        findsNothing,
      );
    });
    expect(tester.takeException(), isNull);
  });
}
