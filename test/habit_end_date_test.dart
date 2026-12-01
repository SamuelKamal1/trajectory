import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';

DateTime today() {
  final now = DateTime.now();
  return DateTime.utc(now.year, now.month, now.day);
}

DateTime day(int offset) => today().add(Duration(days: offset));

Goal habit({
  DateTime? end,
  DateTime? start,
  String title = 'Read',
  String? description,
}) => Goal(
  id: 'habit-1',
  title: title,
  description: description ?? '',
  type: GoalType.recurring,
  startDate: start ?? today(),
  endDate: end,
  frequency: 1,
  period: GoalPeriod.daily,
);

void main() {
  late File databaseFile;
  late GoalDatabase database;
  late SqliteGoalRepository goals;
  late SqliteDailyActionRepository actions;
  late GoalCubit cubit;

  setUp(() {
    databaseFile = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}'
      'trajectory-end-date-${DateTime.now().microsecondsSinceEpoch}.db',
    );
    database = GoalDatabase(databasePath: databaseFile.path);
    goals = SqliteGoalRepository(database: database);
    actions = SqliteDailyActionRepository(database: database);
    cubit = GoalCubit(repository: goals, actionRepository: actions);
  });

  tearDown(() async {
    await database.close();
    if (databaseFile.existsSync()) await databaseFile.delete();
  });

  Future<List<DailyAction>> on(int offset) async => (await actions.getForGoal(
    'habit-1',
  )).where((a) => a.actionDate == day(offset)).toList();

  /// A habit that ended 1 day ago, with three daily sessions of history.
  Future<void> seedEnded({required Set<int> completedDays}) async {
    await goals.saveGoal(habit(start: day(-3), end: day(-1)));
    await actions.generateMissing(
      GoalPlanningService()
          .planRecurring(
            goalId: 'habit-1',
            startDate: day(-3),
            endDate: day(-1),
            frequency: 1,
            period: GoalPeriod.daily,
          )
          .actions,
    );
    for (final offset in completedDays) {
      await actions.complete((await on(offset)).single.id);
    }
    await actions.markMissedBefore(today());
  }

  Future<Goal> loaded() async {
    await cubit.loadGoals();
    return cubit.state.goals.single;
  }

  group('giving an ongoing habit an end date', () {
    for (final state in ['completed', 'skipped']) {
      test('ending today after $state today adds no second session', () async {
        await cubit.addGoal(habit());
        final first = (await on(0)).single;
        state == 'completed'
            ? await actions.complete(first.id)
            : await actions.skip(first.id);

        await cubit.updateGoal(habit(end: day(0)));

        final rows = await actions.getForGoal('habit-1');
        expect(rows.length, 1);
        expect(rows.single.id, first.id);
      });
    }

    test('ending today with nothing done keeps one session', () async {
      await cubit.addGoal(habit());
      await cubit.updateGoal(habit(end: day(0)));
      expect((await actions.getForGoal('habit-1')).length, 1);
    });

    test('ending in a week after completing today is 8 sessions', () async {
      await cubit.addGoal(habit());
      await actions.complete((await on(0)).single.id);
      await cubit.updateGoal(habit(end: day(7)));
      expect((await actions.getForGoal('habit-1')).length, 8);
      expect((await on(0)).length, 1);
    });

    test('ending tomorrow after completing today is 2 sessions', () async {
      await cubit.addGoal(habit());
      await actions.complete((await on(0)).single.id);
      await cubit.updateGoal(habit(end: day(1)));
      expect((await actions.getForGoal('habit-1')).length, 2);
    });
  });

  group('a habit whose end date has passed', () {
    test('completes even with missed sessions', () async {
      await seedEnded(completedDays: {-3, -2});
      final goal = await loaded();
      expect(goal.status, GoalStatus.completed);
      expect((await on(-1)).single.status, DailyActionStatus.missed);
    });

    test('completes when every session was missed', () async {
      await seedEnded(completedDays: {});
      expect((await loaded()).status, GoalStatus.completed);
    });

    test('keeps its real adherence rate', () async {
      await seedEnded(completedDays: {-3, -2});
      final goal = await loaded();
      expect(goal.adherenceRate, closeTo(2 / 3, 0.001));
      expect(goal.adherenceDueSessions, 3);
    });

    test('is not reopened by undoing a session', () async {
      await seedEnded(completedDays: {-3, -2});
      await loaded();
      await actions.undo((await on(-2)).single.id);
      expect((await loaded()).status, GoalStatus.completed);
      expect((await goals.getGoals()).single.status, GoalStatus.completed);
    });

    test('still completes the usual way when everything is done', () async {
      await seedEnded(completedDays: {-3, -2, -1});
      expect((await loaded()).status, GoalStatus.completed);
    });
  });

  group('a habit that ends today or later', () {
    test('ending today with open sessions stays active', () async {
      await cubit.addGoal(habit(end: day(0)));
      expect((await loaded()).status, GoalStatus.active);
    });

    test('ending in the future stays active with missed history', () async {
      await goals.saveGoal(habit(start: day(-3), end: day(5)));
      await actions.generateMissing(
        GoalPlanningService()
            .planRecurring(
              goalId: 'habit-1',
              startDate: day(-3),
              endDate: day(5),
              frequency: 1,
              period: GoalPeriod.daily,
            )
            .actions,
      );
      await actions.markMissedBefore(today());
      expect((await loaded()).status, GoalStatus.active);
    });

    test('undoing a session still reopens a completed habit', () async {
      await cubit.addGoal(habit(end: day(0)));
      final id = (await on(0)).single.id;
      await actions.complete(id);
      expect((await goals.getGoals()).single.status, GoalStatus.completed);
      await actions.undo(id);
      expect((await goals.getGoals()).single.status, GoalStatus.active);
    });
  });

  Future<List<String>> snapshot() async => [
    for (final a in await actions.getForGoal('habit-1'))
      '${a.id}|${a.actionDate.toIso8601String()}|${a.status.value}',
  ];

  group('edits that keep the session count', () {
    test('a title and notes edit leaves every row as it was', () async {
      await cubit.addGoal(habit());
      await actions.complete((await on(0)).single.id);
      final before = await snapshot();
      await cubit.updateGoal(habit(title: 'New', description: 'note'));
      expect(await snapshot(), before);
    });

    test('a title edit on a dated habit leaves every row as it was', () async {
      await cubit.addGoal(habit(end: day(10)));
      await actions.skip((await on(0)).single.id);
      final before = await snapshot();
      await cubit.updateGoal(habit(end: day(10), title: 'New'));
      expect(await snapshot(), before);
    });

    test('a title edit keeps a missed row from earlier days', () async {
      await seedEnded(completedDays: {-3});
      await goals.saveGoal(habit(start: day(-3), end: day(5)));
      final before = await snapshot();
      await cubit.updateGoal(habit(start: day(-3), end: day(5), title: 'New'));
      expect(
        (await snapshot()).where(
          (r) => r.split('|')[1].compareTo(day(0).toIso8601String()) < 0,
        ),
        before.where(
          (r) => r.split('|')[1].compareTo(day(0).toIso8601String()) < 0,
        ),
      );
    });

    for (final done in [false, true]) {
      test(
        'ongoing to a 7 day end trims only rows after it (done=$done)',
        () async {
          await cubit.addGoal(habit());
          if (done) await actions.complete((await on(0)).single.id);
          final before = await snapshot();
          await cubit.updateGoal(habit(end: day(7)));
          final after = await snapshot();
          expect(after, before.sublist(0, 8));
          for (var d = 0; d <= 7; d++) {
            expect((await on(d)).length, 1);
          }
        },
      );

      test('dated to ongoing only extends the window (done=$done)', () async {
        await cubit.addGoal(habit(end: day(7)));
        if (done) await actions.complete((await on(0)).single.id);
        final before = await snapshot();
        await cubit.updateGoal(habit());
        final after = await snapshot();
        expect(after.sublist(0, before.length), before);
        expect((await actions.getForGoal('habit-1')).last.actionDate, day(90));
        for (var d = 0; d <= 90; d++) {
          expect((await on(d)).length, 1, reason: 'day $d');
        }
      });
    }

    test('moving the end date later extends without touching rows', () async {
      await cubit.addGoal(habit(end: day(3)));
      await actions.complete((await on(0)).single.id);
      final before = await snapshot();
      await cubit.updateGoal(habit(end: day(6)));
      final after = await snapshot();
      expect(after.sublist(0, before.length), before);
      expect(after.length, 7);
    });

    test('a completed session after the new end date is kept', () async {
      await cubit.addGoal(habit(end: day(7)));
      await actions.complete((await on(5)).single.id);
      await cubit.updateGoal(habit(end: day(3)));
      expect((await on(5)).single.status, DailyActionStatus.completed);
      expect((await on(4)).length, 0);
      expect((await on(6)).length, 0);
    });

    test('changing the session count still replans future days', () async {
      await cubit.addGoal(habit());
      await cubit.updateGoal(
        Goal(
          id: 'habit-1',
          title: 'Read',
          type: GoalType.recurring,
          startDate: today(),
          frequency: 2,
          period: GoalPeriod.daily,
        ),
      );
      expect((await on(0)).length, 2);
      expect((await on(10)).length, 2);
    });
  });
}
