import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_state.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';

DateTime fixtureToday() {
  final now = DateTime.now();
  return DateTime.utc(now.year, now.month, now.day);
}

void main() {
  late File databaseFile;
  late GoalDatabase database;
  late GoalRepository goalRepository;
  late DailyActionRepository actionRepository;
  late DailyActionCubit cubit;

  setUp(() {
    databaseFile = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}'
      'trajectory-cubit-${DateTime.now().microsecondsSinceEpoch}.db',
    );
    database = GoalDatabase(databasePath: databaseFile.path);
    goalRepository = SqliteGoalRepository(database: database);
    actionRepository = SqliteDailyActionRepository(database: database);
    cubit = DailyActionCubit(
      actionRepository: actionRepository,
      goalRepository: goalRepository,
    );
  });

  tearDown(() async {
    await cubit.close();
    await database.close();
    if (databaseFile.existsSync()) {
      await databaseFile.delete();
    }
  });

  test('loads today after generating missing actions', () async {
    final today = fixtureToday();
    await goalRepository.saveGoal(
      Goal(
        id: 'goal-1',
        title: 'Read',
        type: GoalType.quantitative,
        startDate: today,
        deadline: today,
        targetValue: 4,
        unit: 'pages',
        splitUnits: true,
      ),
    );

    await cubit.loadToday();

    expect(cubit.state.status, DailyActionStatusState.loaded);
    expect(cubit.state.actions, hasLength(4));
    expect(cubit.state.actions.every((a) => a.plannedValue == 1), isTrue);
  });

  test('completes and undoes an action while refreshing state', () async {
    final today = fixtureToday();
    await goalRepository.saveGoal(
      Goal(
        id: 'goal-1',
        title: 'Read',
        type: GoalType.quantitative,
        startDate: today,
        deadline: today,
        targetValue: 4,
        unit: 'pages',
        splitUnits: true,
      ),
    );
    await cubit.loadToday();
    final actionId = cubit.state.actions.first.id;

    await cubit.completeAction(actionId);
    expect(cubit.state.completedCount, 1);
    expect((await goalRepository.getGoals()).single.currentValue, 1);

    await cubit.undoAction(actionId);
    expect(cubit.state.completedCount, 0);
    expect((await goalRepository.getGoals()).single.currentValue, 0);
  });

  test('reports repository failures through state', () async {
    await cubit.completeAction('missing');

    expect(cubit.state.status, DailyActionStatusState.failure);
    expect(
      cubit.state.errorMessage,
      contains('Unable to update daily actions'),
    );
  });

  test('removes deleted goals from the in-memory action state', () async {
    final today = fixtureToday();
    await goalRepository.saveGoal(
      Goal(
        id: 'goal-1',
        title: 'Read',
        type: GoalType.quantitative,
        startDate: today,
        deadline: today,
        targetValue: 4,
        unit: 'pages',
        splitUnits: true,
      ),
    );
    await cubit.loadToday();
    expect(cubit.state.actions, hasLength(4));

    cubit.removeGoal('goal-1');

    expect(cubit.state.actions, isEmpty);
  });

  test('recalculates future actions after a goal edit', () async {
    final today = fixtureToday();
    final goal = Goal(
      id: 'goal-1',
      title: 'Read',
      type: GoalType.quantitative,
      startDate: today,
      deadline: today.add(const Duration(days: 1)),
      targetValue: 4,
      unit: 'pages',
      splitUnits: true,
    );
    await goalRepository.saveGoal(goal);
    await cubit.loadToday();
    final todayDate = DateTime.utc(today.year, today.month, today.day);
    final firstAction = cubit.state.actions.firstWhere(
      (action) => action.actionDate == todayDate,
    );
    await cubit.completeAction(firstAction.id);
    expect(
      (await actionRepository.getById(firstAction.id))!.status,
      DailyActionStatus.completed,
    );

    final updatedGoal = goal.copyWith(targetValue: 6, currentValue: 4);
    await goalRepository.saveGoal(updatedGoal);
    await cubit.recalculateGoal(updatedGoal);

    final futureActions = await actionRepository.getForDateRange(
      todayDate,
      DateTime.utc(
        today.add(const Duration(days: 1)).year,
        today.add(const Duration(days: 1)).month,
        today.add(const Duration(days: 1)).day,
      ),
    );
    expect(
      futureActions
          .where((action) => action.status == DailyActionStatus.completed)
          .length,
      1,
    );
    expect(
      futureActions
          .where((action) => action.status == DailyActionStatus.planned)
          .fold<double>(0, (sum, a) => sum + a.plannedValue),
      2,
    );
  });

  test('refreshes overdue actions after a goal date edit', () async {
    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final goal = Goal(
      id: 'goal-1',
      title: 'Read',
      type: GoalType.quantitative,
      startDate: today,
      deadline: today.add(const Duration(days: 1)),
      targetValue: 4,
      unit: 'pages',
      splitUnits: true,
    );
    await goalRepository.saveGoal(goal);
    await cubit.loadToday();

    final updatedGoal = goal.copyWith(
      startDate: today.subtract(const Duration(days: 2)),
    );
    await goalRepository.saveGoal(updatedGoal);
    await cubit.recalculateGoal(updatedGoal);

    expect(
      cubit.state.actions.any(
        (action) =>
            action.actionDate.isBefore(today) &&
            action.goalId == updatedGoal.id,
      ),
      isTrue,
    );
  });
}
