// Three-day real-user trial of Trajectory (Samuel's request 2026-11-25).
//
// Drives the real cubits against a real SQLite (ffi) database through
// three simulated days of ordinary use and journals what a user would
// see, flagging anything that looks wrong. Day rollover is simulated by
// shifting every stored date back one day (the data then looks exactly
// like "yesterday" to the app), which exercises the app's own rollover
// logic (missed marking, replanning, overdue windows).
//
// Run: flutter test test/usersim_3day_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  test('three-day user trial', () async {
    SharedPreferences.setMockInitialValues({});

    final journal = <String>[];
    final anomalies = <String>[];
    void note(String s) {
      journal.add(s);
      // ignore: avoid_print
      print(s);
    }

    void bug(String s) {
      anomalies.add(s);
      // ignore: avoid_print
      print('ANOMALY: $s');
    }

    final now = DateTime.now().toUtc();
    final today = DateTime.utc(now.year, now.month, now.day);

    final dbFile = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}'
      'trajectory-usersim-${DateTime.now().microsecondsSinceEpoch}.db',
    );
    final database = GoalDatabase(databasePath: dbFile.path);
    final goalRepository = SqliteGoalRepository(database: database);
    final actionRepository = SqliteDailyActionRepository(database: database);

    GoalCubit newGoalCubit() => GoalCubit(
      repository: goalRepository,
      actionRepository: actionRepository,
    );
    DailyActionCubit newActionCubit() => DailyActionCubit(
      actionRepository: actionRepository,
      goalRepository: goalRepository,
    );

    String dayLabel(DateTime d) => '${d.year}-${d.month}-${d.day}';

    Future<List<DailyAction>> todayActions(DailyActionCubit cubit) async {
      return cubit.state.actions
          .where(
            (a) =>
                a.actionDate.year == today.year &&
                a.actionDate.month == today.month &&
                a.actionDate.day == today.day,
          )
          .toList();
    }

    Map<String, int> statusCounts(Iterable<DailyAction> actions) {
      final counts = <String, int>{};
      for (final a in actions) {
        counts[a.status.name] = (counts[a.status.name] ?? 0) + 1;
      }
      return counts;
    }

    Future<void> shiftColumn(String table, String column) async {
      final db = await database.database;
      final rows = await db.query(
        table,
        columns: ['rowid', column],
        where: '$column IS NOT NULL',
      );
      for (final row in rows) {
        final parsed = DateTime.tryParse(row[column] as String);
        if (parsed == null) continue;
        final shifted = parsed.toUtc().subtract(const Duration(days: 1));
        await db.update(
          table,
          {column: shifted.toIso8601String()},
          where: 'rowid = ?',
          whereArgs: [row['rowid']],
        );
      }
    }

    Future<void> shiftDbBackOneDay() async {
      for (final col in [
        'start_date',
        'deadline',
        'end_date',
        'created_at',
        'updated_at',
      ]) {
        await shiftColumn('goals', col);
      }
      for (final col in [
        'action_date',
        'completed_at',
        'created_at',
        'updated_at',
      ]) {
        await shiftColumn('daily_actions', col);
      }
      // The app never moves an action's date: it marks the old row and
      // plans a new one, so a row id always embeds its own action date.
      // Keep that invariant after the simulated shift, otherwise the next
      // replan's deterministic ids collide with the stale ids and
      // insertRegeneratedAction drops the new rows as duplicates.
      final db = await database.database;
      final idRows = await db.query(
        'daily_actions',
        columns: ['rowid', 'id', 'action_date'],
      );
      // Two passes via a temp prefix so renamed ids cannot collide.
      for (final row in idRows) {
        await db.update(
          'daily_actions',
          {'id': 'tmp/${row['rowid']}'},
          where: 'rowid = ?',
          whereArgs: [row['rowid']],
        );
      }
      for (final row in idRows) {
        final id = row['id'] as String;
        final date = (row['action_date'] as String).substring(0, 10);
        final newId = id.replaceFirst(
          RegExp(r'\d{4}-\d{2}-\d{2}'),
          date,
        );
        await db.update(
          'daily_actions',
          {'id': newId},
          where: 'rowid = ?',
          whereArgs: [row['rowid']],
        );
      }
      await shiftColumn('progress_adjustments', 'created_at');
    }

    // ---------------------------------------------------------------- DAY 1
    note('=== DAY 1 (${dayLabel(today)}): fresh install, create goals ===');
    var goalCubit = newGoalCubit();
    var actionCubit = newActionCubit();
    await goalCubit.loadGoals();

    final readGoal = Goal(
      id: 'g-read',
      title: 'Read 200 pages',
      description: 'Read each day and track progress.',
      type: GoalType.quantitative,
      startDate: today,
      deadline: today.add(const Duration(days: 20)),
      targetValue: 200,
      unit: 'pages',
    );
    final workoutGoal = Goal(
      id: 'g-gym',
      title: 'Daily workout',
      type: GoalType.recurring,
      startDate: today,
      endDate: today.add(const Duration(days: 20)),
      frequency: 1,
      period: GoalPeriod.daily,
    );
    final courseGoal = Goal(
      id: 'g-course',
      title: 'Finish course',
      type: GoalType.quantitative,
      startDate: today,
      deadline: today.add(const Duration(days: 2)),
      targetValue: 9,
      unit: 'lessons',
    );
    for (final g in [readGoal, workoutGoal, courseGoal]) {
      await goalCubit.addGoal(g);
    }
    await actionCubit.loadToday();

    var todays = await todayActions(actionCubit);
    note(
      'Day 1 today list: ${todays.length} actions '
      '${statusCounts(todays)}',
    );
    for (final gid in ['g-read', 'g-gym', 'g-course']) {
      final mine = todays.where((a) => a.goalId == gid).toList();
      note(
        '  $gid: ${mine.length} action(s), planned '
        '${mine.map((a) => a.plannedValue).toList()} ${mine.isEmpty ? '' : mine.first.unit}',
      );
      if (mine.isEmpty) bug('Day 1: no actions generated for $gid');
    }

    // Complete one reading action, skip the workout.
    final readToday = todays.where((a) => a.goalId == 'g-read').toList();
    if (readToday.isNotEmpty) {
      await actionCubit.completeAction(readToday.first.id);
    }
    final gymToday = todays.where((a) => a.goalId == 'g-gym').toList();
    String? skippedGymId;
    if (gymToday.isNotEmpty) {
      skippedGymId = gymToday.first.id;
      final preview = await actionCubit.previewSkip(skippedGymId);
      note(
        'Day 1 skip preview for habit: extendsDeadline='
        '${preview?.extendsDeadline}, actions in plan=${preview?.actions.length}',
      );
      await actionCubit.skipAction(skippedGymId);
    }
    todays = await todayActions(actionCubit);
    note(
      'Day 1 after complete+skip: ${statusCounts(todays)} '
      '(state total ${actionCubit.state.actions.length})',
    );
    if (!todays.any(
      (a) => a.id == readToday.first.id && a.status == DailyActionStatus.completed,
    )) {
      bug('Day 1: completed reading action not reflected in today list state');
    }
    // The real screen path reloads goals after completing an action
    // (daily_actions_body.dart), so do the same before reading progress.
    await goalCubit.loadGoals();
    final g1 = goalCubit.state.goals.firstWhere((g) => g.id == 'g-read');
    note('Day 1 g-read currentValue=${g1.currentValue} after one completion');
    if (g1.currentValue <= 0) {
      bug('Day 1: completing an action did not credit goal progress');
    }

    await shiftDbBackOneDay();
    note('--- rollover to day 2 (all stored dates shifted back 1 day) ---');

    // ---------------------------------------------------------------- DAY 2
    note('=== DAY 2: reopen app, mixed use ===');
    goalCubit = newGoalCubit();
    actionCubit = newActionCubit();
    await goalCubit.loadGoals();
    await actionCubit.loadToday();

    final day2All = actionCubit.state.actions;
    note(
      'Day 2 state window: ${day2All.length} actions '
      '${statusCounts(day2All)}',
    );
    final day1Leftovers = day2All.where(
      (a) =>
          a.actionDate.isBefore(today) &&
          a.status == DailyActionStatus.planned,
    );
    if (day1Leftovers.isNotEmpty) {
      bug(
        'Day 2: ${day1Leftovers.length} action(s) from day 1 still planned '
        'instead of missed',
      );
    }
    final day1Missed = day2All.where(
      (a) =>
          a.actionDate.isBefore(today) &&
          a.status == DailyActionStatus.missed,
    );
    note('Day 2: ${day1Missed.length} action(s) from day 1 marked missed');

    todays = await todayActions(actionCubit);
    note(
      'Day 2 today list: ${todays.length} actions ${statusCounts(todays)}',
    );
    if (todays.isEmpty) bug('Day 2: no actions for today');
    for (final gid in ['g-read', 'g-gym', 'g-course']) {
      if (!todays.any((a) => a.goalId == gid)) {
        bug('Day 2: no today action for $gid');
      }
    }

    // Undo yesterday's skipped workout. Restoring a past-dated action
    // lands on 'missed' (the rollover immediately re-marks it), which is
    // the documented habit behavior: a missed habit action stays on its
    // date and is still completable. Only 'skipped' would be wrong.
    if (skippedGymId != null) {
      await actionCubit.undoSkip(skippedGymId);
      final restored = await actionRepository.getById(skippedGymId);
      note('Day 2 undo-skip on habit: status=${restored?.status.name}');
      if (restored?.status != DailyActionStatus.planned &&
          restored?.status != DailyActionStatus.missed) {
        bug('Day 2: undo-skip did not restore the action');
      }
    }

    // Complete two course lessons.
    final courseToday = todays
        .where((a) => a.goalId == 'g-course')
        .toList();
    for (final a in courseToday.take(2)) {
      await actionCubit.completeAction(a.id);
    }
    var g3 = goalCubit.state.goals.firstWhere((g) => g.id == 'g-course');
    await goalCubit.loadGoals();
    g3 = goalCubit.state.goals.firstWhere((g) => g.id == 'g-course');
    note('Day 2 g-course currentValue=${g3.currentValue}');

    // Extend the course deadline (edit flow).
    await goalCubit.updateGoal(
      g3.copyWith(deadline: today.add(const Duration(days: 5))),
    );
    final g3Actions = await actionRepository.getForGoal('g-course');
    final g3Future = g3Actions.where(
      (a) =>
          !a.actionDate.isBefore(today) &&
          a.status == DailyActionStatus.planned,
    );
    final g3Done = g3Actions.where(
      (a) => a.status == DailyActionStatus.completed,
    );
    note(
      'Day 2 after deadline extension: ${g3Future.length} planned future '
      'actions, ${g3Done.length} completed kept',
    );
    if (g3Future.isEmpty) {
      bug('Day 2: deadline extension left no future planned actions');
    }

    await shiftDbBackOneDay();
    note('--- rollover to day 3 ---');

    // ---------------------------------------------------------------- DAY 3
    note('=== DAY 3: finish a goal, check buckets ===');
    goalCubit = newGoalCubit();
    actionCubit = newActionCubit();
    await goalCubit.loadGoals();
    await actionCubit.loadToday();

    final day3All = actionCubit.state.actions;
    note(
      'Day 3 state window: ${day3All.length} actions '
      '${statusCounts(day3All)}',
    );
    todays = await todayActions(actionCubit);
    note(
      'Day 3 today list: ${todays.length} actions ${statusCounts(todays)}',
    );

    // Finish the course goal: complete its remaining today actions, then
    // top up progress to target like a user entering their real number.
    for (final a in todays.where((a) => a.goalId == 'g-course')) {
      if (a.status == DailyActionStatus.planned) {
        await actionCubit.completeAction(a.id);
      }
    }
    await goalCubit.loadGoals();
    g3 = goalCubit.state.goals.firstWhere((g) => g.id == 'g-course');
    note(
      'Day 3 g-course after completing today: currentValue='
      '${g3.currentValue}/${g3.targetValue} status=${g3.status.name}',
    );
    if (g3.status != GoalStatus.completed) {
      await goalCubit.updateProgress('g-course', 9);
      await goalCubit.loadGoals();
      g3 = goalCubit.state.goals.firstWhere((g) => g.id == 'g-course');
      note(
        'Day 3 g-course after manual progress to target: status='
        '${g3.status.name}',
      );
    }
    if (g3.status != GoalStatus.completed) {
      bug('Day 3: reaching target did not mark the goal completed');
    }

    // A completed goal should not keep generating work.
    await actionCubit.loadToday();
    final g3FuturePlanned = (await actionRepository.getForGoal('g-course'))
        .where(
          (a) =>
              a.actionDate.isAfter(today) &&
              a.status == DailyActionStatus.planned,
        )
        .toList();
    note(
      'Day 3 completed goal: ${g3FuturePlanned.length} planned actions '
      'left after today',
    );
    if (g3FuturePlanned.isNotEmpty) {
      bug(
        'Day 3: completed goal still has ${g3FuturePlanned.length} planned '
        'future actions',
      );
    }

    // Home buckets.
    await goalCubit.loadGoals();
    final state = goalCubit.state;
    note(
      'Day 3 home: total=${state.goals.length} completed='
      '${state.completedGoals.length} counted=${state.summaryCountedGoals.length}',
    );
    if (state.completedGoals.isEmpty) {
      bug('Day 3: Completed bucket empty after finishing a goal');
    }
    if (state.summaryCountedGoals.any((g) => g.id == 'g-course')) {
      bug('Day 3: completed goal still counted in overall progress');
    }
    for (var i = 0; i < 5; i++) {
      goalCubit.selectFilter(i);
      note(
        'Day 3 filter $i -> ${goalCubit.state.filteredGoals.length} goals',
      );
    }

    // History sanity: missed days from day 1 should still be visible.
    final g1Actions = await actionRepository.getForGoal('g-read');
    note('Day 3 g-read history: ${statusCounts(g1Actions)}');

    note('');
    note('================ JOURNAL END ================');
    if (anomalies.isEmpty) {
      note('No anomalies detected.');
    } else {
      note('ANOMALIES (${anomalies.length}):');
      for (final a in anomalies) {
        note(' - $a');
      }
    }

    await database.close();
    if (dbFile.existsSync()) await dbFile.delete();
  });
}
