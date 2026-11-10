import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_state.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';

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
    final today = DateTime.now();
    await goalRepository.saveGoal(
      Goal(
        id: 'goal-1',
        title: 'Read',
        type: GoalType.quantitative,
        startDate: today,
        deadline: today,
        targetValue: 4,
        unit: 'pages',
      ),
    );

    await cubit.loadToday();

    expect(cubit.state.status, DailyActionStatusState.loaded);
    expect(cubit.state.actions, hasLength(1));
    expect(cubit.state.actions.single.plannedValue, 4);
  });

  test('completes and undoes an action while refreshing state', () async {
    final today = DateTime.now();
    await goalRepository.saveGoal(
      Goal(
        id: 'goal-1',
        title: 'Read',
        type: GoalType.quantitative,
        startDate: today,
        deadline: today,
        targetValue: 4,
        unit: 'pages',
      ),
    );
    await cubit.loadToday();
    final actionId = cubit.state.actions.single.id;

    await cubit.completeAction(actionId);
    expect(cubit.state.completedCount, 1);
    expect((await goalRepository.getGoals()).single.currentValue, 4);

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
}
