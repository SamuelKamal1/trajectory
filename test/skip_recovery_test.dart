import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';

void main() {
  late GoalDatabase db;
  late SqliteGoalRepository gr;
  late SqliteDailyActionRepository ar;
  late GoalCubit gc;
  late DailyActionCubit ac;
  late String path;
  final now = DateTime.now();
  final today = DateTime.utc(now.year, now.month, now.day);
  Goal goal({
    int days = 1,
    double target = 10,
    double? cap,
    String unit = 'pages',
  }) => Goal(
    id: 'g',
    title: 'Read',
    type: GoalType.quantitative,
    startDate: today,
    deadline: today.add(Duration(days: days)),
    targetValue: target,
    unit: unit,
    splitUnits: unit == 'pages',
    dailyCap: cap,
  );
  setUp(() {
    path = '/tmp/skip-${DateTime.now().microsecondsSinceEpoch}.db';
    db = GoalDatabase(databasePath: path);
    gr = SqliteGoalRepository(database: db);
    ar = SqliteDailyActionRepository(database: db);
    gc = GoalCubit(repository: gr, actionRepository: ar);
    ac = DailyActionCubit(goalRepository: gr, actionRepository: ar);
  });
  tearDown(() async {
    await gc.close();
    await ac.close();
    await db.close();
    if (File(path).existsSync()) File(path).deleteSync();
  });
  Future<double> pending(DateTime date) async => (await ar.getForDate(date))
      .where((a) => a.status == DailyActionStatus.planned)
      .fold<double>(0.0, (s, a) => s + a.plannedValue);
  test(
    'skip and persistent undo preserve progress, total and other today work',
    () async {
      await gc.addGoal(goal());
      await ac.loadToday();
      final id = ac.state.actions.first.id;
      await ac.skipAction(id);
      expect(await pending(today), 4);
      expect(await pending(today.add(const Duration(days: 1))), 6);
      await ac.loadToday();
      await ac.undoSkip(id);
      expect((await gr.getGoals()).single.currentValue, 0);
      expect(await pending(today), 5);
      expect(await pending(today.add(const Duration(days: 1))), 5);
    },
  );
  test('last day requires explicit extension, cancel is zero writes', () async {
    await gc.addGoal(goal(days: 0));
    await ac.loadToday();
    final id = ac.state.actions.first.id;
    final preview = (await ar.previewSkip(id))!;
    expect(preview.extendsDeadline, true);
    expect(preview.goal.deadline, today.add(const Duration(days: 1)));
    await ac.skipAction(id);
    expect(ac.state.errorMessage, contains('skipExtensionRequired'));
    expect((await ar.getById(id))!.status, DailyActionStatus.planned);
    expect((await gr.getGoals()).single.deadline, today);
    await ac.skipAction(
      id,
      approvedEnd: preview.goal.deadline!.toIso8601String(),
    );
    expect((await ar.getById(id))!.status, DailyActionStatus.skipped);
    expect(await pending(today), 9);
    expect(await pending(today.add(const Duration(days: 1))), 1);
    expect((await gr.getGoals()).single.currentValue, 0);
    await ac.undoSkip(id);
    expect(
      (await gr.getGoals()).single.deadline,
      today.add(const Duration(days: 1)),
    );
    expect(
      await pending(today) + await pending(today.add(const Duration(days: 1))),
      10,
    );
  });
  test('cap infeasibility extends minimally without exceeding cap', () async {
    await gc.addGoal(goal(target: 2, cap: 1));
    await ac.loadToday();
    final id = ac.state.actions.first.id;
    final p = (await ar.previewSkip(id))!;
    expect(p.goal.deadline, today.add(const Duration(days: 2)));
    await ac.skipAction(id, approvedEnd: p.goal.deadline!.toIso8601String());
    expect(await pending(today), 0);
    expect(await pending(today.add(const Duration(days: 1))), 1);
    expect(await pending(today.add(const Duration(days: 2))), 1);
    expect(ac.state.infeasibleGoalIds, isEmpty);
  });
  test(
    'undo after a later completion never overwrites that progress',
    () async {
      await gc.addGoal(goal());
      await ac.loadToday();
      final id = ac.state.actions.first.id;
      await ac.skipAction(id);
      final other = (await ar.getForDate(
        today,
      )).firstWhere((a) => a.status == DailyActionStatus.planned);
      await ac.completeAction(other.id);
      await ac.undoSkip(id);
      expect((await gr.getGoals()).single.currentValue, 1);
      expect((await ar.getById(other.id))!.status, DailyActionStatus.completed);
      expect(
        await pending(today) +
            await pending(today.add(const Duration(days: 1))),
        9,
      );
    },
  );
  test('expired goal skip moves work ahead after confirmation', () async {
    final g = Goal(
      id: 'g',
      title: 'Old',
      type: GoalType.quantitative,
      startDate: today.subtract(const Duration(days: 2)),
      deadline: today.subtract(const Duration(days: 1)),
      targetValue: 2,
      unit: 'pages',
      splitUnits: true,
    );
    await gr.saveGoal(g);
    await ar.save(
      DailyAction(
        id: 'old',
        goalId: 'g',
        actionDate: g.deadline!,
        plannedValue: 1,
        unit: 'pages',
      ),
    );
    final p = (await ar.previewSkip('old'))!;
    expect(p.extendsDeadline, true);
    expect(p.goal.deadline, today);
    await ar.setSkippedWithPlan(
      'old',
      undo: false,
      approvedEnd: p.goal.deadline!.toIso8601String(),
    );
    expect(await pending(today), 2);
    expect((await ar.getById('old'))!.status, DailyActionStatus.skipped);
  });
  test(
    'recurring skip undo restores occurrence, never adds catch-up',
    () async {
      final g = Goal(
        id: 'g',
        title: 'Habit',
        type: GoalType.recurring,
        startDate: today,
        endDate: today.add(const Duration(days: 1)),
        frequency: 1,
        period: GoalPeriod.daily,
      );
      await gc.addGoal(g);
      await ac.loadToday();
      final id = ac.state.actions.first.id;
      await ac.skipAction(id);
      expect((await ar.getForGoal('g')).length, 2);
      await ac.undoSkip(id);
      expect((await ar.getById(id))!.status, DailyActionStatus.planned);
      expect((await ar.getForGoal('g')).length, 2);
    },
  );
  test('selected weekdays extension uses earliest allowed date', () async {
    final weekday = today.add(const Duration(days: 3)).weekday;
    await gr.saveGoal(
      goal(days: 0, target: 1).copyWith(availableWeekdays: [weekday]),
    );
    await ar.save(
      DailyAction(
        id: 'a',
        goalId: 'g',
        actionDate: today,
        plannedValue: 1,
        unit: 'pages',
      ),
    );
    final p = (await ar.previewSkip('a'))!;
    expect(p.goal.deadline, today.add(const Duration(days: 3)));
    expect(p.actions.every((a) => a.actionDate.weekday == weekday), true);
  });
  test('stale extension consent cannot accept a different date', () async {
    await gc.addGoal(goal(days: 0, target: 2));
    await ac.loadToday();
    final id = ac.state.actions.first.id;
    final p = (await ar.previewSkip(id))!;
    final g = (await gr.getGoals()).single;
    await gr.saveGoal(g.copyWith(dailyCap: .5));
    await expectLater(
      ar.setSkippedWithPlan(
        id,
        undo: false,
        approvedEnd: p.goal.deadline!.toIso8601String(),
      ),
      throwsStateError,
    );
    expect((await ar.getById(id))!.status, DailyActionStatus.planned);
    expect((await gr.getGoals()).single.deadline, today);
  });
  test('forced plan write failure rolls back skip and extension', () async {
    await gc.addGoal(goal(days: 0));
    await ac.loadToday();
    final id = ac.state.actions.first.id;
    final p = (await ar.previewSkip(id))!;
    await (await db.database).execute(
      "CREATE TRIGGER reject_new BEFORE INSERT ON daily_actions BEGIN SELECT RAISE(ABORT,'test'); END",
    );
    await expectLater(
      ar.setSkippedWithPlan(
        id,
        undo: false,
        approvedEnd: p.goal.deadline!.toIso8601String(),
      ),
      throwsA(anything),
    );
    expect((await ar.getById(id))!.status, DailyActionStatus.planned);
    expect((await gr.getGoals()).single.deadline, today);
  });
  test('older skips outside overdue window remain discoverable', () async {
    await gr.saveGoal(goal());
    await ar.save(
      DailyAction(
        id: 'old-skip',
        goalId: 'g',
        actionDate: today.subtract(const Duration(days: 30)),
        plannedValue: 1,
        unit: 'pages',
        status: DailyActionStatus.skipped,
      ),
    );
    await ac.loadToday();
    expect(ac.state.actions.any((a) => a.id == 'old-skip'), true);
  });
  test('undo skip on a completed goal is refused with goalNotActive', () async {
    // Samuel's flow: skip today's row, finish the remaining plan so the goal
    // completes, then try to undo the skip.
    await gc.addGoal(goal(days: 1, target: 2));
    await ac.loadToday();
    final todayRow = ac.state.actions.firstWhere(
      (a) => a.actionDate == today,
      orElse: () => ac.state.actions.first,
    );
    await ac.skipAction(todayRow.id);
    expect(ac.state.errorMessage, isNull);
    expect(
      (await ar.getById(todayRow.id))!.status,
      DailyActionStatus.skipped,
    );
    // Completing a row replans the remaining ones and changes their ids,
    // so re-fetch before each completion.
    var rows = (await ar.getForDate(today.add(const Duration(days: 1))))
        .where((a) => a.status == DailyActionStatus.planned)
        .toList();
    expect(rows, isNotEmpty);
    await ac.completeAction(rows.first.id);
    rows = (await ar.getForDate(today.add(const Duration(days: 1))))
        .where((a) => a.status == DailyActionStatus.planned)
        .toList();
    expect(
      rows,
      isNotEmpty,
      reason: 'the replan must keep the still-owed page',
    );
    await ac.completeAction(rows.first.id);
    expect((await gr.getGoals()).single.status, GoalStatus.completed);
    await ac.undoSkip(todayRow.id);
    expect(ac.state.errorMessage, contains('goalNotActive'));
    expect(
      (await ar.getById(todayRow.id))!.status,
      DailyActionStatus.skipped,
    );
  });
}
