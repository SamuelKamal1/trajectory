import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_form_cubit.dart';

void main() {
  late File databaseFile;
  late GoalDatabase database;
  late GoalCubit cubit;

  setUp(() {
    databaseFile = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}'
      'trajectory-goal-cubit-${DateTime.now().microsecondsSinceEpoch}.db',
    );
    database = GoalDatabase(databasePath: databaseFile.path);
    cubit = GoalCubit(
      repository: SqliteGoalRepository(database: database),
      actionRepository: SqliteDailyActionRepository(database: database),
    );
  });

  tearDown(() async {
    await cubit.close();
    await database.close();
    if (databaseFile.existsSync()) {
      await databaseFile.delete();
    }
  });

  test(
    'generates persisted actions when a quantitative goal is saved',
    () async {
      final start = DateTime.now();
      await cubit.addGoal(
        Goal(
          id: 'goal-1',
          title: 'Read',
          type: GoalType.quantitative,
          startDate: start,
          deadline: start.add(const Duration(days: 2)),
          targetValue: 9,
          unit: 'pages',
        ),
      );

      final actions = await SqliteDailyActionRepository(
        database: database,
      ).getForDateRange(start, start.add(const Duration(days: 2)));

      expect(cubit.state.errorMessage, isNull);
      expect(actions, hasLength(3));
      expect(
        actions.fold<double>(0, (sum, action) => sum + action.plannedValue),
        9,
      );
    },
  );

  test('rejects current progress above the target before saving', () {
    expect(
      () => Goal(
        id: 'goal-1',
        title: 'Read',
        type: GoalType.quantitative,
        startDate: DateTime.now(),
        deadline: DateTime.now().add(const Duration(days: 1)),
        targetValue: 5,
        currentValue: 6,
        unit: 'pages',
      ),
      throwsArgumentError,
    );
  });

  test(
    'reports a missing quantitative schedule without saving the goal',
    () async {
      await cubit.addGoal(
        Goal(
          id: 'goal-1',
          title: 'Read',
          type: GoalType.quantitative,
          startDate: DateTime.now(),
          targetValue: 5,
          unit: 'pages',
        ),
      );

      expect(cubit.state.errorMessage, contains('deadline or end date'));
      expect(
        await SqliteGoalRepository(database: database).getGoals(),
        isEmpty,
      );
    },
  );

  test('derives recurring progress from completed scheduled actions', () async {
    final start = DateTime.now();
    await cubit.addGoal(
      Goal(
        id: 'habit-1',
        title: 'Exercise',
        type: GoalType.recurring,
        startDate: start,
        endDate: start.add(const Duration(days: 2)),
        frequency: 1,
        period: GoalPeriod.daily,
        durationMinutes: 30,
      ),
    );

    final actionRepository = SqliteDailyActionRepository(database: database);
    final actions = await actionRepository.getForDateRange(
      start,
      start.add(const Duration(days: 2)),
    );
    expect(actions, hasLength(3));

    await actionRepository.complete(actions.first.id);
    await cubit.loadGoals();

    final savedGoal = cubit.state.goals.single;
    expect(savedGoal.currentValue, 30);
    expect(savedGoal.targetValue, 90);
    expect(savedGoal.progress, closeTo(1 / 3, 0.000001));
  });

  test('publishes edited goal dates immediately', () async {
    final start = DateTime.now();
    final goal = Goal(
      id: 'goal-1',
      title: 'Read',
      type: GoalType.quantitative,
      startDate: start,
      deadline: start.add(const Duration(days: 2)),
      targetValue: 9,
      unit: 'pages',
    );
    await cubit.addGoal(goal);

    final updatedDeadline = start.add(const Duration(days: 5));
    await cubit.updateGoal(goal.copyWith(deadline: updatedDeadline));

    expect(cubit.state.goals.single.deadline, updatedDeadline.toUtc());
  });

  test('persists and publishes an edited recurring duration', () async {
    final start = DateTime.now();
    final goal = Goal(
      id: 'habit-1',
      title: 'Exercise',
      type: GoalType.recurring,
      startDate: start,
      endDate: start.add(const Duration(days: 2)),
      frequency: 1,
      period: GoalPeriod.daily,
      durationMinutes: 30,
    );
    await cubit.addGoal(goal);

    final updatedGoal = goal.copyWith(durationMinutes: 45);
    await cubit.updateGoal(updatedGoal);

    expect(cubit.state.goals.single.durationMinutes, 45);
    final savedGoals = await SqliteGoalRepository(
      database: database,
    ).getGoals();
    expect(savedGoals.single.durationMinutes, 45);

    final actions = await SqliteDailyActionRepository(
      database: database,
    ).getForDateRange(start, start.add(const Duration(days: 2)));
    expect(actions, isNotEmpty);
    expect(actions.every((action) => action.plannedValue == 45), isTrue);
  });

  test('form preserves selected dates when creating an edited goal', () async {
    final original = Goal(
      id: 'goal-1',
      title: 'Read',
      type: GoalType.quantitative,
      startDate: DateTime.utc(2026, 11, 1),
      deadline: DateTime.utc(2026, 11, 3),
      targetValue: 9,
      unit: 'pages',
    );
    final form = GoalFormCubit(initialGoal: original);
    addTearDown(form.close);

    final updatedDeadline = DateTime(2026, 11, 10);
    form.setDeadline(updatedDeadline);

    expect(form.createGoal().deadline, DateTime.utc(2026, 11, 10));
  });
}
