import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/domain/models/daily_action_status.dart';
import 'package:trajectory/features/Goals/domain/models/daily_action.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';

/// When the budget cannot fit a goal's work before its deadline, the
/// priority pass reports a conflict. The unplaced units must not silently
/// vanish: they are still owed by the goal and must return to the plan
/// once the budget has room again, and the conflict notice must clear.
void main() {
  late GoalDatabase db;
  late SqliteGoalRepository gr;
  late SqliteDailyActionRepository ar;
  late GoalCubit gc;
  late DailyActionCubit ac;
  late String path;
  final now = DateTime.now();
  final today = DateTime.utc(now.year, now.month, now.day);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    path = '/tmp/conflict-restore-${DateTime.now().microsecondsSinceEpoch}.db';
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

  Future<void> setBudget(String minutes) async {
    final sql = await db.database;
    await sql.rawInsert(
      'INSERT OR REPLACE INTO app_settings(key,value) VALUES(?,?)',
      ['daily_minutes', minutes],
    );
  }

  double pendingUnits(List<DailyAction> actions) => actions
      .where(
        (a) =>
            a.status == DailyActionStatus.planned ||
            a.status == DailyActionStatus.missed,
      )
      .fold(0.0, (sum, a) => sum + a.plannedValue);

  test('conflict units stay owed and return when the budget has room',
      () async {
    // 9 pages x 30 min over 3 days = 270 min of work; budget 60/day fits
    // only 6 pages, so 3 pages cannot be placed before the deadline.
    await gc.addGoal(
      Goal(
        id: 'tight',
        title: 'مراجعة',
        type: GoalType.quantitative,
        startDate: today,
        deadline: today.add(const Duration(days: 2)),
        targetValue: 9,
        currentValue: 0,
        unit: 'pages',
        minutesPerUnit: 30,
        priority: 3,
      ),
    );
    await setBudget('60');
    await ac.loadToday();

    // The conflict is reported with the missing amount, and the rows hold
    // only what fits.
    expect(ac.state.scheduleConflicts, hasLength(1));
    expect(ac.state.scheduleConflicts.single.goalTitle, 'مراجعة');
    expect(ac.state.scheduleConflicts.single.unplacedUnits, 3);
    expect(ac.state.scheduleConflicts.single.missingMinutes, 90);
    expect(pendingUnits(await ar.getForGoal('tight')), 6,
        reason: 'only the units that fit are in the plan while over budget');

    // The goal still owes 9 - 0 pages. Raising the budget must bring the
    // missing 3 back without any edit to the goal.
    await setBudget('120');
    await ac.applySchedulingSettings();

    expect(ac.state.scheduleConflicts, isEmpty,
        reason: 'the notice disappears when the budget suffices');
    expect(pendingUnits(await ar.getForGoal('tight')), 9,
        reason: 'the dropped units return to the plan');
    for (var i = 0; i < 3; i++) {
      final day = today.add(Duration(days: i));
      final minutes = pendingUnits(await ar.getForDate(day)) * 30;
      expect(minutes, lessThanOrEqualTo(120),
          reason: 'restored units respect the budget on day $i');
    }
  });

  test('a still-tight budget keeps the conflict and loses nothing',
      () async {
    await gc.addGoal(
      Goal(
        id: 'tight',
        title: 'مراجعة',
        type: GoalType.quantitative,
        startDate: today,
        deadline: today.add(const Duration(days: 2)),
        targetValue: 9,
        currentValue: 0,
        unit: 'pages',
        minutesPerUnit: 30,
        priority: 3,
      ),
    );
    await setBudget('60');
    await ac.loadToday();
    expect(ac.state.scheduleConflicts, hasLength(1));

    // Re-running the pass with the same tight budget neither restores nor
    // drops further, and keeps reporting the same conflict.
    await ac.applySchedulingSettings();
    expect(ac.state.scheduleConflicts, hasLength(1));
    expect(ac.state.scheduleConflicts.single.unplacedUnits, 3);
    expect(pendingUnits(await ar.getForGoal('tight')), 6);

    // A full recalc of the goal also keeps the owed units reachable: the
    // single-goal planner replans the whole remaining amount.
    await gc.updateGoal(
      (await gr.getGoals()).single.copyWith(title: 'مراجعة'),
    );
    expect(pendingUnits(await ar.getForGoal('tight')), 9);
  });
}
