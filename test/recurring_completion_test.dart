import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';

DateTime _today() {
  final now = DateTime.now();
  return DateTime.utc(now.year, now.month, now.day);
}

void main() {
  late File databaseFile;
  late GoalDatabase database;
  late SqliteGoalRepository goalRepository;
  late SqliteDailyActionRepository actionRepository;

  setUp(() {
    databaseFile = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}'
      'trajectory-recurring-${DateTime.now().microsecondsSinceEpoch}.db',
    );
    database = GoalDatabase(databasePath: databaseFile.path);
    goalRepository = SqliteGoalRepository(database: database);
    actionRepository = SqliteDailyActionRepository(database: database);
  });

  tearDown(() async {
    await database.close();
    if (databaseFile.existsSync()) {
      await databaseFile.delete();
    }
  });

  Goal recurringGoal() {
    return Goal(
      id: 'rec-1',
      title: 'Gym',
      type: GoalType.recurring,
      startDate: _today(),
      endDate: _today().add(const Duration(days: 1)),
      frequency: 1,
      period: GoalPeriod.daily,
    );
  }

  List<DailyAction> actions() {
    return [
      DailyAction(
        id: 'rec-1-d1',
        goalId: 'rec-1',
        actionDate: _today(),
        plannedValue: 1,
        unit: 'session',
      ),
      DailyAction(
        id: 'rec-1-d2',
        goalId: 'rec-1',
        actionDate: _today().add(const Duration(days: 1)),
        plannedValue: 1,
        unit: 'session',
      ),
    ];
  }

  test('completing the last planned action completes a recurring goal', () async {
    await goalRepository.saveGoal(recurringGoal());
    await actionRepository.generateMissing(actions());

    await actionRepository.complete('rec-1-d1');
    expect(
      (await goalRepository.getGoals()).single.status,
      GoalStatus.active,
    );

    await actionRepository.complete('rec-1-d2');
    expect(
      (await goalRepository.getGoals()).single.status,
      GoalStatus.completed,
    );
  });

  test('undoing an action reopens a completed recurring goal', () async {
    await goalRepository.saveGoal(recurringGoal());
    await actionRepository.generateMissing(actions());
    await actionRepository.complete('rec-1-d1');
    await actionRepository.complete('rec-1-d2');
    expect(
      (await goalRepository.getGoals()).single.status,
      GoalStatus.completed,
    );

    await actionRepository.undo('rec-1-d2');
    expect(
      (await goalRepository.getGoals()).single.status,
      GoalStatus.active,
    );
  });

  test('loadGoals completes a recurring goal whose actions are all done', () async {
    await goalRepository.saveGoal(recurringGoal());
    await actionRepository.generateMissing(actions());
    // Legacy data shape: actions done, goal still active.
    final db = await actionRepository.database;
    await db.update(
      'daily_actions',
      {'status': 'completed'},
      where: 'goal_id = ?',
      whereArgs: ['rec-1'],
    );

    final cubit = GoalCubit(
      repository: goalRepository,
      actionRepository: actionRepository,
    );
    addTearDown(cubit.close);
    await cubit.loadGoals();

    expect(cubit.state.goals.single.status, GoalStatus.completed);
    expect(
      (await goalRepository.getGoals()).single.status,
      GoalStatus.completed,
    );
  });

  test('recurring goal with open actions stays active on load', () async {
    await goalRepository.saveGoal(recurringGoal());
    await actionRepository.generateMissing(actions());

    final cubit = GoalCubit(
      repository: goalRepository,
      actionRepository: actionRepository,
    );
    addTearDown(cubit.close);
    await cubit.loadGoals();

    expect(cubit.state.goals.single.status, GoalStatus.active);
  });
}
