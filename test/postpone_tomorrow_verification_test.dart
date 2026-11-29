import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';
import 'package:trajectory/features/Goals/domain/services/workload_service.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';

/// Answers Samuel's question directly: does "انقل الأقل أولوية لبكرة"
/// really move work to tomorrow, or does it just drop it? These tests read
/// the actual daily_actions rows before and after the button's code path,
/// with priority scheduling in its default (on) state, and prove:
///   - the moved goal's pending rows leave today and reappear on tomorrow,
///   - higher-priority goals, habits, completed and skipped rows stay put
///     (which is why "some tasks disappeared, not all"),
///   - no planned work is lost in the move.
void main() {
  late GoalDatabase db;
  late SqliteGoalRepository gr;
  late SqliteDailyActionRepository ar;
  late GoalCubit gc;
  late DailyActionCubit ac;
  late String path;
  final now = DateTime.now();
  final today = DateTime.utc(now.year, now.month, now.day);
  final tomorrow = today.add(const Duration(days: 1));

  Goal goal(
    String id,
    String title, {
    int end = 1,
    double target = 4,
    int priority = 0,
  }) =>
      Goal(
        id: id,
        title: title,
        type: GoalType.quantitative,
        startDate: today,
        deadline: today.add(Duration(days: end)),
        targetValue: target,
        currentValue: 0,
        unit: 'pages',
        splitUnits: true,
        minutesPerUnit: 30,
        priority: priority,
      );

  List<DailyAction> rowsFor(
    List<DailyAction> actions,
    String goalId,
    DateTime day,
  ) =>
      actions
          .where((a) => a.goalId == goalId && a.actionDate == day)
          .toList();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    path = '/tmp/postpone-verify-${DateTime.now().microsecondsSinceEpoch}.db';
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

  Future<void> seedBudget(String minutes) async {
    final sql = await db.database;
    await sql.insert('app_settings', {
      'key': 'daily_minutes',
      'value': minutes,
    });
    // priority_scheduling is intentionally left unset: the app treats an
    // absent value as ON, which is Samuel's real configuration.
  }

  test('moved work really reappears on tomorrow; the rest stays on today',
      () async {
    await gc.addGoal(goal('high', 'قراءة', priority: 1));
    await gc.addGoal(goal('low', 'مذاكرة', priority: 9));
    await gc.addGoal(
      Goal(
        id: 'habit',
        title: 'رياضة',
        type: GoalType.recurring,
        startDate: today,
        endDate: today.add(const Duration(days: 4)),
        frequency: 2,
        period: GoalPeriod.daily,
        durationMinutes: 20,
        priority: 5,
      ),
    );
    // Today carries 60 + 60 + 40 = 160 known minutes against a 100 budget.
    await seedBudget('100');

    final beforeToday = await ar.getForDate(today);
    final highTodayIds =
        rowsFor(beforeToday, 'high', today).map((a) => a.id).toSet();
    final habitTodayIds =
        rowsFor(beforeToday, 'habit', today).map((a) => a.id).toSet();
    expect(rowsFor(beforeToday, 'low', today), isNotEmpty,
        reason: 'low starts planned on today');
    expect(highTodayIds, isNotEmpty);
    expect(habitTodayIds, isNotEmpty);

    final moved = await ac.postponeLowPriorityForToday();

    // The button reports exactly what it moved.
    expect(moved, ['مذاكرة']);

    // Today's rows: low is gone, everything else is untouched. This is the
    // "some tasks disappeared, not all" Samuel saw. The rows are kept as
    // 'rescheduled' history (not deleted), which is what stops the action
    // generator from resurrecting them on the next app load.
    final afterToday = await ar.getForDate(today);
    expect(
      rowsFor(afterToday, 'low', today)
          .every((a) => a.status == DailyActionStatus.rescheduled),
      isTrue,
      reason: "today's rows for the moved goal are marked, not deleted",
    );
    expect(
      rowsFor(afterToday, 'low', today)
          .where((a) =>
              a.status == DailyActionStatus.planned ||
              a.status == DailyActionStatus.missed),
      isEmpty,
      reason: 'moved goal no longer has pending rows today',
    );
    expect(rowsFor(afterToday, 'high', today).map((a) => a.id).toSet(),
        highTodayIds,
        reason: 'higher-priority goal keeps its exact rows on today');
    expect(rowsFor(afterToday, 'habit', today).map((a) => a.id).toSet(),
        habitTodayIds,
        reason: 'habits are pinned and never moved');

    // Tomorrow's rows: the disappeared work reappears there, in full.
    final lowRows = await ar.getForGoal('low');
    final lowPlanned = lowRows
        .where((a) => a.status == DailyActionStatus.planned)
        .toList();
    expect(rowsFor(lowPlanned, 'low', tomorrow), isNotEmpty,
        reason: 'moved work reappears on tomorrow');
    expect(
      lowPlanned.every((a) => !a.actionDate.isBefore(tomorrow)),
      isTrue,
      reason: 'nothing of the moved goal is left on today or in the past',
    );
    expect(
      lowPlanned.fold<double>(0, (s, a) => s + a.plannedValue),
      4,
      reason: 'no work lost: all 4 pages survive the move',
    );

    // Today now fits the budget, which is why the button stopped.
    final workload = workloadForDay(
      await gr.getGoals(),
      await ar.getForDate(today),
      today,
    );
    expect(workload.exceeds(100), isFalse);

    // Simulate a full app-open reload after the press (generate-missing,
    // missed recovery and the automatic stage-2 pass all run): the move
    // must survive it.
    await ac.loadToday();
    final reloadedToday = await ar.getForDate(today);
    expect(
      rowsFor(reloadedToday, 'low', today)
          .where((a) =>
              a.status == DailyActionStatus.planned ||
              a.status == DailyActionStatus.missed),
      isEmpty,
      reason: 'the automatic pass does not pull moved work back to today',
    );
    // Tomorrow cannot hold the moved work: high (60) + habit (40) already
    // consume the 100-minute budget, so the automatic pass unplaces what
    // does not fit and surfaces it as a conflict instead of losing it or
    // pulling it back to today.
    final tomorrowRows = rowsFor(await ar.getForDate(tomorrow), 'low', tomorrow);
    final keptUnits =
        tomorrowRows.fold<double>(0, (s, a) => s + a.plannedValue);
    expect(
      keptUnits * 30 + 60 + 40,
      lessThanOrEqualTo(100),
      reason: 'tomorrow stays inside the budget after the automatic pass',
    );
    final conflict =
        ac.state.scheduleConflicts.where((c) => c.goalId == 'low').firstOrNull;
    expect(
      conflict,
      isNotNull,
      reason: 'the unplaced remainder is surfaced as a conflict, not lost',
    );
    expect(
      keptUnits + (conflict?.unplacedUnits ?? 0),
      4,
      reason: 'no work lost: kept rows + reported unplaced units add up to 4',
    );
  });

  test('completed and skipped rows stay on today; only pending work moves',
      () async {
    await gc.addGoal(goal('mix', 'مشروع', priority: 9, end: 2, target: 9));
    await gc.addGoal(goal('other', 'تدريب', priority: 1, end: 3));
    final mixToday = rowsFor(await ar.getForGoal('mix'), 'mix', today);
    expect(mixToday.length, greaterThanOrEqualTo(3));
    await ar.complete(mixToday[0].id);
    await ar.skip(mixToday[1].id);
    await seedBudget('60');

    final moved = await ac.postponeLowPriorityForToday();
    expect(moved, ['مشروع']);

    final mixAfter = await ar.getForGoal('mix');
    final mixTodayAfter = rowsFor(mixAfter, 'mix', today);
    expect(
      mixTodayAfter
          .singleWhere((a) => a.id == mixToday[0].id)
          .status,
      DailyActionStatus.completed,
      reason: 'the completed row is not touched',
    );
    expect(
      mixTodayAfter
          .singleWhere((a) => a.id == mixToday[1].id)
          .status,
      DailyActionStatus.skipped,
      reason: 'the skipped row is not touched',
    );
    expect(
      mixTodayAfter.where((a) =>
          a.status == DailyActionStatus.planned ||
          a.status == DailyActionStatus.missed),
      isEmpty,
      reason: 'no pending rows left today',
    );
    expect(
      mixTodayAfter
          .singleWhere((a) => a.id == mixToday[2].id)
          .status,
      DailyActionStatus.rescheduled,
      reason: 'the pending row is marked rescheduled, not deleted',
    );
    expect(
      rowsFor(mixAfter, 'mix', tomorrow)
          .where((a) => a.status == DailyActionStatus.planned),
      isNotEmpty,
      reason: 'the pending remainder reappears from tomorrow',
    );

    // The higher-priority goal keeps all of its today rows.
    final otherToday =
        rowsFor(await ar.getForGoal('other'), 'other', today);
    expect(otherToday, isNotEmpty);
    expect(
      otherToday.every((a) => a.status == DailyActionStatus.planned),
      isTrue,
    );
  });

  test('a goal with a daily cap stays moved after a reload', () async {
    await gc.addGoal(
      goal('capped', 'تلخيص', priority: 9, end: 4, target: 9)
          .copyWith(dailyCap: 3),
    );
    await gc.addGoal(goal('other', 'تدريب', priority: 1, end: 3));
    // Today: capped 3 x 30 = 90 min + other 30 min = 120 against 60.
    await seedBudget('60');

    final moved = await ac.postponeLowPriorityForToday();
    expect(moved, ['تلخيص']);
    expect(
      rowsFor(await ar.getForDate(today), 'capped', today)
          .where((a) =>
              a.status == DailyActionStatus.planned ||
              a.status == DailyActionStatus.missed),
      isEmpty,
    );

    // A full app-open reload (loadToday runs the missed-work recovery,
    // which replans every quantitative goal): the capped goal must not be
    // pulled back onto today.
    await ac.loadToday();
    expect(
      rowsFor(await ar.getForDate(today), 'capped', today)
          .where((a) =>
              a.status == DailyActionStatus.planned ||
              a.status == DailyActionStatus.missed),
      isEmpty,
      reason: 'the capped goal is not replanned back onto today',
    );
    final cappedTomorrow = rowsFor(
      await ar.getForDate(tomorrow),
      'capped',
      tomorrow,
    ).where((a) => a.status == DailyActionStatus.planned).toList();
    expect(cappedTomorrow, isNotEmpty,
        reason: 'its work starts tomorrow instead');
    expect(
      cappedTomorrow.fold<double>(0, (s, a) => s + a.plannedValue),
      lessThanOrEqualTo(3),
      reason: 'the daily cap still holds',
    );
  });
}
