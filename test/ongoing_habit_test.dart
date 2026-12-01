import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_state.dart';

/// Calendar today in UTC, the unit every planner and repository compares.
DateTime today() {
  final now = DateTime.now();
  return DateTime.utc(now.year, now.month, now.day);
}

DateTime day(int offset) => today().add(Duration(days: offset));

Goal habit({DateTime? start, DateTime? end, int frequency = 1}) {
  return Goal(
    id: 'habit-1',
    title: 'Read',
    type: GoalType.recurring,
    startDate: start ?? today(),
    endDate: end,
    frequency: frequency,
    period: GoalPeriod.daily,
  );
}

void main() {
  group('RecurringHorizon', () {
    const horizon = RecurringHorizon();

    test('a habit with an end date plans up to that date', () {
      final goal = habit(end: day(10));
      expect(horizon.planningEnd(goal, today()), day(10));
      expect(RecurringHorizon.isOngoing(goal), isFalse);
    });

    test('an ongoing habit keeps a window ahead of today', () {
      final goal = habit(start: day(-30));
      expect(horizon.planningEnd(goal, today()), day(90));
      expect(RecurringHorizon.isOngoing(goal), isTrue);
    });

    test('an ongoing habit starting later plans from its start date', () {
      final goal = habit(start: day(20));
      expect(horizon.rollingStart(goal, today()), day(20));
      expect(horizon.planningEnd(goal, today()), day(110));
    });

    test('the rolling window never starts before today', () {
      final goal = habit(start: day(-40));
      expect(horizon.rollingStart(goal, today()), today());
    });
  });

  group('Goal', () {
    test('a habit may have no end date', () {
      expect(habit().endDate, isNull);
    });

    test('a dash is shown only when no session was due', () {
      final fresh = habit().copyWith(adherenceDueSessions: 0);
      expect(fresh.showsAdherenceDash, isTrue);
      expect(habit().showsAdherenceDash, isFalse);
      expect(
        habit().copyWith(adherenceDueSessions: 3).showsAdherenceDash,
        isFalse,
      );
    });

    test('a habit with an end date still rejects one before the start', () {
      expect(
        () => habit(start: day(5), end: day(1)),
        throwsArgumentError,
      );
    });
  });

  group('adherence', () {
    late File databaseFile;
    late GoalDatabase database;
    late SqliteGoalRepository goalRepository;
    late SqliteDailyActionRepository actionRepository;

    setUp(() {
      databaseFile = File(
        '${Directory.systemTemp.path}${Platform.pathSeparator}'
        'trajectory-ongoing-${DateTime.now().microsecondsSinceEpoch}.db',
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

    test('a habit starting today has nothing due yet, not 100%', () async {
      await goalRepository.saveGoal(habit());
      final goal = (await goalRepository.getGoals()).single;
      expect(goal.adherenceDueSessions, 0);
      expect(goal.adherenceRate, 0);
      expect(goal.progress, 0);
      expect(goal.showsAdherenceDash, isTrue);
    });

    test('a habit that started yesterday counts only past sessions', () async {
      await goalRepository.saveGoal(habit(start: day(-1), frequency: 2));
      final goal = (await goalRepository.getGoals()).single;
      expect(goal.adherenceDueSessions, 2);
      expect(goal.showsAdherenceDash, isFalse);
      expect(goal.progress, 0);
    });

    test('one of two past sessions completed is half', () async {
      await goalRepository.saveGoal(habit(start: day(-1), frequency: 2));
      await actionRepository.generateMissing([
        DailyAction(
          id: 'a-1',
          goalId: 'habit-1',
          actionDate: day(-1),
          plannedValue: 1,
          unit: 'session',
        ),
        DailyAction(
          id: 'a-2',
          goalId: 'habit-1',
          actionDate: day(-1),
          plannedValue: 1,
          unit: 'session',
        ),
      ]);
      await actionRepository.complete('a-1');
      final goal = (await goalRepository.getGoals()).single;
      expect(goal.progress, 0.5);
      expect(goal.status, GoalStatus.active);
    });

    test('an ongoing habit is measured up to today, not past its window',
        () async {
      await goalRepository.saveGoal(habit(start: day(-3)));
      await actionRepository.generateMissing([
        for (var offset = -3; offset < 0; offset++)
          DailyAction(
            id: 'a$offset',
            goalId: 'habit-1',
            actionDate: day(offset),
            plannedValue: 1,
            unit: 'session',
          ),
      ]);
      await actionRepository.complete('a-3');
      await actionRepository.complete('a-2');
      final goal = (await goalRepository.getGoals()).single;
      expect(goal.adherenceDueSessions, 3);
      expect(goal.progress, closeTo(2 / 3, 1e-9));
    });
  });

  group('rolling window', () {
    late File databaseFile;
    late GoalDatabase database;
    late SqliteGoalRepository goalRepository;
    late SqliteDailyActionRepository actionRepository;

    setUp(() {
      databaseFile = File(
        '${Directory.systemTemp.path}${Platform.pathSeparator}'
        'trajectory-window-${DateTime.now().microsecondsSinceEpoch}.db',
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

    Future<List<DailyAction>> actions() =>
        actionRepository.getForGoal('habit-1');

    test('adding an ongoing habit plans the whole window', () async {
      final cubit = GoalCubit(
        repository: goalRepository,
        actionRepository: actionRepository,
      );
      await cubit.addGoal(habit());

      final planned = await actions();
      expect(planned.length, RecurringHorizon.defaultWindowDays + 1);
      expect(planned.first.actionDate, today());
      expect(planned.last.actionDate, day(90));

      final goal = cubit.state.goals.single;
      expect(goal.endDate, isNull);
      expect(goal.targetValue, isNull);
      expect(goal.status, GoalStatus.active);
    });

    test('a short window is extended back to the horizon', () async {
      final cubit = GoalCubit(
        repository: goalRepository,
        actionRepository: actionRepository,
      );
      await cubit.addGoal(habit());
      final db = await database.database;
      await db.delete(
        'daily_actions',
        where: 'goal_id = ? AND action_date > ?',
        whereArgs: ['habit-1', day(5).toIso8601String()],
      );
      expect((await actions()).last.actionDate, day(5));

      await DailyActionCubit(
        actionRepository: actionRepository,
        goalRepository: goalRepository,
      ).generateMissingActions();

      expect((await actions()).last.actionDate, day(90));
    });

    test('a long gap still plans today for an ongoing habit', () async {
      await goalRepository.saveGoal(habit(start: day(-200)));
      await actionRepository.generateMissing([
        for (var offset = -200; offset <= -190; offset++)
          DailyAction(
            id: 'old$offset',
            goalId: 'habit-1',
            actionDate: day(offset),
            plannedValue: 1,
            unit: 'session',
          ),
      ]);

      await DailyActionCubit(
        actionRepository: actionRepository,
        goalRepository: goalRepository,
      ).generateMissingActions();

      final planned = await actions();
      expect(
        planned.where((a) => a.actionDate == today()),
        isNotEmpty,
      );
      expect(planned.last.actionDate, day(90));
    });

    test('giving an ongoing habit an end date trims the window', () async {
      final cubit = GoalCubit(
        repository: goalRepository,
        actionRepository: actionRepository,
      );
      await cubit.addGoal(habit());
      final goal = cubit.state.goals.single;
      await cubit.updateGoal(goal.copyWith(endDate: day(5)));

      final planned = await actions();
      expect(planned.last.actionDate, day(5));
      expect(cubit.state.goals.single.endDate, day(5));
    });
  });

  group('refresh cost', () {
    late File databaseFile;
    late GoalDatabase database;
    late SqliteGoalRepository goalRepository;
    late SqliteDailyActionRepository actionRepository;

    setUp(() {
      databaseFile = File(
        '${Directory.systemTemp.path}${Platform.pathSeparator}'
        'trajectory-cost-${DateTime.now().microsecondsSinceEpoch}.db',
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

    test('a full window is not rewritten by a refresh', () async {
      final cubit = GoalCubit(
        repository: goalRepository,
        actionRepository: actionRepository,
      );
      await cubit.addGoal(habit());
      // A value the planner would never produce: if the window were rebuilt
      // it would come back as the planned 1.
      final db = await database.database;
      await db.update(
        'daily_actions',
        {'planned_value': 99.0},
        where: 'goal_id = ? AND action_date = ?',
        whereArgs: ['habit-1', day(60).toIso8601String()],
      );

      await DailyActionCubit(
        actionRepository: actionRepository,
        goalRepository: goalRepository,
      ).generateMissingActions();

      final row = (await actionRepository.getForDate(day(60))).single;
      expect(row.plannedValue, 99.0);
    });

    test('a short window is still rebuilt', () async {
      final cubit = GoalCubit(
        repository: goalRepository,
        actionRepository: actionRepository,
      );
      await cubit.addGoal(habit());
      final db = await database.database;
      await db.delete(
        'daily_actions',
        where: 'goal_id = ? AND action_date > ?',
        whereArgs: ['habit-1', day(10).toIso8601String()],
      );

      await DailyActionCubit(
        actionRepository: actionRepository,
        goalRepository: goalRepository,
      ).generateMissingActions();

      expect(
        (await actionRepository.getForGoal('habit-1')).last.actionDate,
        day(90),
      );
    });

    test('the last planned date is one lookup', () async {
      await goalRepository.saveGoal(habit());
      expect(await actionRepository.lastPlannedDate('habit-1'), isNull);
      await actionRepository.generateMissing([
        DailyAction(
          id: 'one',
          goalId: 'habit-1',
          actionDate: day(3),
          plannedValue: 1,
          unit: 'session',
        ),
      ]);
      expect(await actionRepository.lastPlannedDate('habit-1'), day(3));
    });

    test('only skipped rows are read for the reversible list', () async {
      await goalRepository.saveGoal(habit(start: day(-5)));
      await actionRepository.generateMissing([
        for (var offset = -5; offset < 0; offset++)
          DailyAction(
            id: 'row$offset',
            goalId: 'habit-1',
            actionDate: day(offset),
            plannedValue: 1,
            unit: 'session',
          ),
      ]);
      await actionRepository.complete('row-5');
      await actionRepository.skip('row-4');

      final skipped = await actionRepository.getSkippedForGoal('habit-1');
      expect(skipped.map((a) => a.id), ['row-4']);
    });

    test('counts tell open from finished without row payloads', () async {
      await goalRepository.saveGoal(habit());
      await actionRepository.generateMissing([
        DailyAction(
          id: 'open',
          goalId: 'habit-1',
          actionDate: day(1),
          plannedValue: 1,
          unit: 'session',
        ),
        DailyAction(
          id: 'done',
          goalId: 'habit-1',
          actionDate: today(),
          plannedValue: 1,
          unit: 'session',
        ),
      ]);
      await actionRepository.complete('done');

      final counts = await actionRepository.actionCounts('habit-1');
      expect(counts.total, 2);
      expect(counts.open, 1);
    });

    test('the chart reads only its own window and goal', () async {
      final cubit = GoalCubit(
        repository: goalRepository,
        actionRepository: actionRepository,
      );
      await cubit.addGoal(habit());
      await cubit.addGoal(
        Goal(
          id: 'habit-2',
          title: 'Walk',
          type: GoalType.recurring,
          startDate: today(),
          frequency: 1,
          period: GoalPeriod.daily,
          durationMinutes: 30,
        ),
      );
      final actionCubit = DailyActionCubit(
        actionRepository: actionRepository,
        goalRepository: goalRepository,
      );
      final days = await actionCubit.loadRecentActivity(
        cubit.state.goals.firstWhere((g) => g.id == 'habit-1'),
      );

      expect(days.length, 14);
      // One session of one minute for this habit, not this habit plus the
      // other one on the same day.
      expect(days.last.planned, 1);
    });

    test('habit details do not read history for pace statistics', () async {
      await goalRepository.saveGoal(habit(start: day(-30)));
      final actionCubit = DailyActionCubit(
        actionRepository: actionRepository,
        goalRepository: goalRepository,
      );
      expect(
        await actionCubit.loadGoalStats(habit(start: day(-30))),
        isNull,
      );
    });
  });

  group('completion', () {
    late File databaseFile;
    late GoalDatabase database;
    late SqliteGoalRepository goalRepository;
    late SqliteDailyActionRepository actionRepository;

    setUp(() {
      databaseFile = File(
        '${Directory.systemTemp.path}${Platform.pathSeparator}'
        'trajectory-done-${DateTime.now().microsecondsSinceEpoch}.db',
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

    Future<void> seed(Goal goal) async {
      await goalRepository.saveGoal(goal);
      await actionRepository.generateMissing([
        DailyAction(
          id: 'done-1',
          goalId: goal.id,
          actionDate: today(),
          plannedValue: 1,
          unit: 'session',
        ),
        DailyAction(
          id: 'done-2',
          goalId: goal.id,
          actionDate: day(1),
          plannedValue: 1,
          unit: 'session',
        ),
      ]);
    }

    test('an ongoing habit is not completed when its actions run out',
        () async {
      await seed(habit());
      await actionRepository.complete('done-1');
      await actionRepository.complete('done-2');

      final goal = (await goalRepository.getGoals()).single;
      expect(goal.status, GoalStatus.active);
    });

    test('a habit with an end date still completes', () async {
      await seed(habit(end: day(1)));
      await actionRepository.complete('done-1');
      await actionRepository.complete('done-2');

      final goal = (await goalRepository.getGoals()).single;
      expect(goal.status, GoalStatus.completed);
    });

    test('loading goals does not complete an ongoing habit', () async {
      await seed(habit());
      await actionRepository.complete('done-1');
      await actionRepository.complete('done-2');

      final cubit = GoalCubit(
        repository: goalRepository,
        actionRepository: actionRepository,
      );
      await cubit.loadGoals();

      expect(cubit.state.goals.single.status, GoalStatus.active);
    });
  });

  group('goals screen status', () {
    test('a habit with nothing due yet is not off track', () {
      const state = GoalState();
      final fresh = habit().copyWith(adherenceDueSessions: 0);
      expect(
        state.scheduleStatus(fresh),
        GoalScheduleStatus.onTrack,
      );
      final behind = habit().copyWith(
        adherenceDueSessions: 3,
        adherenceRate: 0.5,
      );
      expect(state.scheduleStatus(behind), GoalScheduleStatus.offTrack);
    });
  });
}
