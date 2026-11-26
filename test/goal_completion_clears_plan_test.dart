// Regression test: completing a quantitative goal EARLY through the manual
// progress dialog (updateProgress) must clear the goal's remaining planned
// actions. Before the fix, updateProgress only flipped the status to
// completed while generation and recovery passes skip non-active goals, so
// the leftover plan kept surfacing as ordinary tasks for a finished goal
// (found in the three-day user simulation, build 33 and earlier).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';

void main() {
  late GoalDatabase database;
  late SqliteGoalRepository goalRepository;
  late SqliteDailyActionRepository actionRepository;
  late GoalCubit goalCubit;
  late DailyActionCubit actionCubit;
  late DateTime today;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final file = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}'
      'traj-complete-${DateTime.now().microsecondsSinceEpoch}.db',
    );
    database = GoalDatabase(databasePath: file.path);
    goalRepository = SqliteGoalRepository(database: database);
    actionRepository = SqliteDailyActionRepository(database: database);
    goalCubit = GoalCubit(
      repository: goalRepository,
      actionRepository: actionRepository,
    );
    actionCubit = DailyActionCubit(
      actionRepository: actionRepository,
      goalRepository: goalRepository,
    );
    final now = DateTime.now().toUtc();
    today = DateTime.utc(now.year, now.month, now.day);
    await goalCubit.addGoal(
      Goal(
        id: 'g-course',
        title: 'Finish course',
        description: '',
        type: GoalType.quantitative,
        startDate: today,
        deadline: today.add(const Duration(days: 3)),
        targetValue: 4,
        unit: 'lessons',
        priority: 2,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await actionCubit.loadToday();
  });

  tearDown(() async {
    await goalCubit.close();
    await actionCubit.close();
  });

  Future<List<DailyAction>> plannedAfterToday() async {
    final rows = await actionRepository.getForGoal('g-course');
    return rows
        .where(
          (a) =>
              a.actionDate.isAfter(today) &&
              (a.status == DailyActionStatus.planned ||
                  a.status == DailyActionStatus.missed),
        )
        .toList();
  }

  test('plan exists before completion (setup sanity)', () async {
    expect(await plannedAfterToday(), isNotEmpty);
  });

  test('completing via the progress dialog clears the remaining plan', () async {
    expect(await plannedAfterToday(), isNotEmpty);

    await goalCubit.updateProgress('g-course', 4);
    expect(goalCubit.state.errorMessage, isNull);

    final goal = goalCubit.state.goals.firstWhere((g) => g.id == 'g-course');
    expect(goal.status, GoalStatus.completed);
    expect(
      await plannedAfterToday(),
      isEmpty,
      reason:
          'a completed goal must not keep planned actions for later days; '
          'they surface as tasks for a finished goal',
    );

    // A full app-reopen refresh must not resurrect them either.
    await actionCubit.loadToday();
    expect(await plannedAfterToday(), isEmpty);
  });
}
