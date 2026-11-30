import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trajectory/core/locale/localization_delegates.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_state.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_body.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';

void main() {
  testWidgets('a rejected plan edit keeps saved goals visible', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(540, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final n = DateTime.now();
    final today = DateTime.utc(n.year, n.month, n.day);
    final db = GoalDatabase(
      databasePath:
          '${Directory.systemTemp.path}/goals-failure-${n.microsecondsSinceEpoch}.db',
    );
    final gr = SqliteGoalRepository(database: db);
    final ar = SqliteDailyActionRepository(database: db);
    final gc = GoalCubit(repository: gr, actionRepository: ar);
    final ac = DailyActionCubit(goalRepository: gr, actionRepository: ar);
    final first = Goal(
      id: 'g1',
      title: 'Course one',
      type: GoalType.quantitative,
      startDate: today,
      deadline: today.add(const Duration(days: 1)),
      targetValue: 10,
      unit: 'lessons',
    );
    await tester.runAsync(() async {
      await gc.addGoal(first);
      await gc.addGoal(
        Goal(
          id: 'g2',
          title: 'Course two',
          type: GoalType.quantitative,
          startDate: today,
          deadline: today.add(const Duration(days: 1)),
          targetValue: 10,
          unit: 'lessons',
        ),
      );
      await gc.updateGoal(first.copyWith(dailyCap: 2));
    });
    expect(gc.state.status, GoalStatusState.failure);
    expect(gc.state.errorMessage, contains('planInfeasible:quantitative'));
    expect(gc.state.goals, hasLength(2));
    await tester.runAsync(() async {
      final habit = Goal(
        id: 'habit',
        title: 'Gym',
        type: GoalType.recurring,
        startDate: today,
        endDate: today,
        frequency: 1,
        period: GoalPeriod.weekly,
        availableWeekdays: [(today.weekday % 7) + 1],
      );
      await gc.addGoal(habit);
      expect(gc.state.errorMessage, contains('planInfeasible'));
      expect(gc.state.errorMessage, isNot(contains('quantitative')));
      expect(await gr.getGoals(), hasLength(2));
      await gc.updateGoal(first.copyWith(dailyCap: 2));
      expect(gc.state.errorMessage, contains('planInfeasible:quantitative'));
    });
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        home: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: gc),
            BlocProvider.value(value: ac),
          ],
          child: const Scaffold(body: GoalsBody()),
        ),
      ),
    );
    await tester.pump();
    expect(find.textContaining("Work won't finish"), findsOneWidget);
    expect(find.byKey(const ValueKey('goal-card-g1')), findsOneWidget);
    expect(find.byKey(const ValueKey('goal-card-g2')), findsOneWidget);
    await tester.runAsync(() async {
      expect(await gr.getGoals(), hasLength(2));
      await gc.loadGoals();
    });
    await tester.pump();
    expect(gc.state.errorMessage, isNull);
    expect(find.byKey(const ValueKey('goal-card-g1')), findsOneWidget);
    expect(find.byKey(const ValueKey('goal-card-g2')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.runAsync(() async {
      await gc.close();
      await ac.close();
      await db.close();
    });
  });
}
