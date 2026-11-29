import 'package:shared_preferences/shared_preferences.dart';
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

  Goal goal(
    String id, {
    int start = 0,
    int end = 1,
    double target = 4,
    double? minutesPerUnit,
    double? dailyCap,
    int priority = 0,
  }) => Goal(
    id: id,
    title: id,
    type: GoalType.quantitative,
    startDate: today.add(Duration(days: start)),
    deadline: today.add(Duration(days: end)),
    targetValue: target,
    unit: 'pages',
    splitUnits: true,
    minutesPerUnit: minutesPerUnit,
    dailyCap: dailyCap,
    priority: priority,
  );

  Goal habit(String id, {int days = 3, int minutes = 60}) => Goal(
    id: id,
    title: id,
    type: GoalType.recurring,
    startDate: today,
    endDate: today.add(Duration(days: days - 1)),
    frequency: 1,
    period: GoalPeriod.daily,
    durationMinutes: minutes,
  );

  Future<void> seedSetting(String key, String value) async {
    final sql = await db.database;
    await sql.rawInsert(
      'INSERT OR REPLACE INTO app_settings(key,value) VALUES(?,?)',
      [key, value],
    );
  }

  bool isPending(DailyAction a) =>
      a.status == DailyActionStatus.planned ||
      a.status == DailyActionStatus.missed;

  /// Known planned minutes per day across habits and quantitative goals,
  /// the same accounting the workload panel uses.
  Future<Map<DateTime, double>> knownMinutesPerDay() async {
    final rows = await ar.getForDateRange(
      today,
      today.add(const Duration(days: 30)),
    );
    final byId = {for (final g in await gr.getGoals()) g.id: g};
    final result = <DateTime, double>{};
    for (final a in rows) {
      if (!isPending(a)) continue;
      final g = byId[a.goalId];
      if (g == null) continue;
      final rate = g.type == GoalType.recurring
          ? (g.durationMinutes == null ? null : 1.0)
          : g.minutesPerUnit;
      if (rate == null) continue;
      result.update(
        a.actionDate,
        (v) => v + a.plannedValue * rate,
        ifAbsent: () => a.plannedValue * rate,
      );
    }
    return result;
  }

  Future<double> pendingUnits(String goalId) async {
    final rows = await ar.getForGoal(goalId);
    return rows
        .where(isPending)
        .fold<double>(0, (sum, a) => sum + a.plannedValue);
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    path = '/tmp/stage2-${DateTime.now().microsecondsSinceEpoch}.db';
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

  test('over-budget day is rebalanced to the lower-priority goal; what '
      'does not fit is reported, not dropped', () async {
    // Each goal plans 2 units/day (60 min) over today and tomorrow.
    await gc.addGoal(
      goal('high', end: 1, target: 4, minutesPerUnit: 30, priority: 1),
    );
    await gc.addGoal(
      goal('low', end: 1, target: 4, minutesPerUnit: 30, priority: 9),
    );
    await seedSetting('daily_minutes', '60');
    await ac.loadToday();

    // Only the higher-priority goal keeps its minutes today.
    expect(await pendingUnits('high'), 4);
    expect(await pendingUnits('low'), 0);
    final minutes = await knownMinutesPerDay();
    expect(minutes[today], 60);

    // Tomorrow fits only the higher-priority goal as well: the other 4
    // units (120 min) have nowhere to go and surface as a conflict.
    expect(ac.state.scheduleConflicts, hasLength(1));
    final conflict = ac.state.scheduleConflicts.single;
    expect(conflict.goalId, 'low');
    expect(conflict.unplacedUnits, 4);
    expect(conflict.missingMinutes, 120);
    expect(conflict.competingGoalTitles, ['high']);
  });

  test('when room exists, moved units land on later days, totals are '
      'preserved, and there is no conflict', () async {
    // 'pages' is countable, so the planner's integer split for 5 over 4
    // days is 2/1/1/1: today starts one unit over budget and one whole
    // unit must move back.
    await gc.addGoal(
      goal('high', end: 1, target: 2, minutesPerUnit: 30, priority: 1),
    );
    await gc.addGoal(
      goal('low', end: 3, target: 5, minutesPerUnit: 30, priority: 9),
    );
    await seedSetting('daily_minutes', '60');
    await ac.loadToday();

    expect(await pendingUnits('high'), 2);
    expect(await pendingUnits('low'), 5);
    final minutes = await knownMinutesPerDay();
    for (final entry in minutes.entries) {
      expect(
        entry.value,
        lessThanOrEqualTo(60 + 1e-6),
        reason: '${entry.key} exceeds the budget',
      );
    }
    // The lowest-priority goal gave up today's excess, not the other one.
    final lowToday = (await ar.getForGoal('low'))
        .where((a) => a.actionDate == today && isPending(a))
        .fold<double>(0, (sum, a) => sum + a.plannedValue);
    expect(lowToday, 1);
    expect(ac.state.scheduleConflicts, isEmpty);
  });

  test('habit minutes stay pinned while quantitative work moves around '
      'them', () async {
    await gc.addGoal(habit('read', days: 3, minutes: 60));
    await gc.addGoal(
      goal('low', end: 2, target: 3, minutesPerUnit: 30, priority: 9),
    );
    await seedSetting('daily_minutes', '100');
    await ac.loadToday();

    // 40 free minutes a day fit one 30-minute unit a day: nothing moves.
    expect(await pendingUnits('low'), 3);
    expect(ac.state.scheduleConflicts, isEmpty);

    // Squeeze the budget to 80: only 20 free minutes remain each day, too
    // little for a whole 30-minute unit, so all three units are reported.
    await seedSetting('daily_minutes', '80');
    await ac.loadToday();
    expect(ac.state.scheduleConflicts, hasLength(1));
    expect(ac.state.scheduleConflicts.single.goalId, 'low');
    expect(ac.state.scheduleConflicts.single.unplacedUnits, 3);
    expect(ac.state.scheduleConflicts.single.missingMinutes, 90);

    // The habit keeps every one of its 60-minute days either way.
    final habitRows = (await ar.getForGoal('read')).where(isPending).toList();
    final perDay = <DateTime, double>{};
    for (final a in habitRows) {
      perDay.update(
        a.actionDate,
        (v) => v + a.plannedValue,
        ifAbsent: () => a.plannedValue,
      );
    }
    expect(perDay.length, 3);
    for (final minutes in perDay.values) {
      expect(minutes, 60);
    }
  });

  test('with the setting off, plans stay per-goal even when over budget',
      () async {
    await gc.addGoal(
      goal('high', end: 1, target: 4, minutesPerUnit: 30, priority: 1),
    );
    await gc.addGoal(
      goal('low', end: 1, target: 4, minutesPerUnit: 30, priority: 9),
    );
    await seedSetting('daily_minutes', '60');
    await seedSetting('priority_scheduling', '0');
    await ac.loadToday();

    // The stage-1 planner's even split stands: both goals keep 2 units
    // today and tomorrow, and no conflict is reported.
    expect(await pendingUnits('low'), 4);
    expect(ac.state.scheduleConflicts, isEmpty);
    final minutes = await knownMinutesPerDay();
    expect(minutes[today], 120);
  });

  test('completing a unit keeps the completed row and replans the rest',
      () async {
    await gc.addGoal(
      goal('g', end: 2, target: 6, minutesPerUnit: 30, priority: 1),
    );
    await seedSetting('daily_minutes', '90');
    await ac.loadToday();

    final todays = (await ar.getForGoal('g'))
        .where((a) => a.actionDate == today && isPending(a))
        .toList();
    expect(todays, isNotEmpty);
    await ac.completeAction(todays.first.id);
    await ac.loadToday();

    final rows = await ar.getForGoal('g');
    final completed = rows.where(
      (a) => a.status == DailyActionStatus.completed,
    );
    expect(completed.map((a) => a.id), contains(todays.first.id));
    final remaining = rows
        .where(isPending)
        .fold<double>(0, (sum, a) => sum + a.plannedValue);
    expect(
      remaining + completed.fold<double>(0, (s, a) => s + a.completedValue),
      6,
    );
    expect(ac.state.scheduleConflicts, isEmpty);
  });

  test('conflicts clear once the budget fits again', () async {
    await gc.addGoal(
      goal('high', end: 1, target: 4, minutesPerUnit: 30, priority: 1),
    );
    await gc.addGoal(
      goal('low', end: 1, target: 4, minutesPerUnit: 30, priority: 9),
    );
    await seedSetting('daily_minutes', '60');
    await ac.loadToday();
    expect(ac.state.scheduleConflicts, hasLength(1));

    await seedSetting('daily_minutes', '500');
    await ac.loadToday();
    expect(ac.state.scheduleConflicts, isEmpty);
    expect(await pendingUnits('low'), 4);
  });
}
