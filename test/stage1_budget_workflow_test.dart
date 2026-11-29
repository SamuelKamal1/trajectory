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
import 'package:trajectory/features/Goals/presentation/bloc/goal_form_cubit.dart';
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
    double target = 10,
    double current = 0,
  }) => Goal(
    id: id,
    title: id,
    type: GoalType.quantitative,
    startDate: today.add(Duration(days: start)),
    deadline: today.add(Duration(days: end)),
    targetValue: target,
    currentValue: current,
    unit: 'pages',
    splitUnits: true,
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    path = '/tmp/stage1-${DateTime.now().microsecondsSinceEpoch}.db';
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

  test('update with cleared limits replans from today, not original start',
      () async {
    // Goal started 10 days ago, 20 pages over the original 20-day range.
    await gc.addGoal(goal('g', start: -10, end: 10, target: 20));
    // Simulate a cap having been set and cleared again.
    await gc.updateGoal(
      goal('g', start: -10, end: 10, target: 20).copyWith(dailyCap: 4),
    );
    await gc.updateGoal(goal('g', start: -10, end: 10, target: 20));
    final actions = await ar.getForGoal('g');
    final future = actions
        .where(
          (a) =>
              !a.actionDate.isBefore(today) &&
              a.status == DailyActionStatus.planned,
        )
        .toList();
    // Unit actions split each day into single-page rows, so assert the
    // total: the remaining 20 pages must be fully replanned from today.
    // Splitting over the original 21-day range and dropping past days
    // would leave only 11 pages planned.
    expect(future.fold<double>(0, (s, a) => s + a.plannedValue), 20);
    expect(future.every((a) => !a.actionDate.isAfter(today.add(const Duration(days: 10)))), isTrue);
  });

  test('daily cap zero means no limit in the form', () {
    final form = GoalFormCubit();
    form.setStartDate(today);
    form.setDeadline(today.add(const Duration(days: 4)));
    form.titleController.text = 'cap zero';
    form.targetValueController.text = '10';
    form.unitController.text = 'pages';
    form.dailyCapController.text = '0';
    final created = form.createGoal();
    expect(created.dailyCap, isNull);
    // A negative value is also treated as no limit rather than saved.
    form.dailyCapController.text = '-2';
    expect(form.createGoal().dailyCap, isNull);
    form.dailyCapController.text = '3';
    expect(form.createGoal().dailyCap, 3);
    form.close();
  });

  Future<void> seedBudget(String minutes) async {
    final sql = await db.database;
    await sql.insert('app_settings', {'key': 'daily_minutes', 'value': minutes});
    // Stage 1 covers the manual postpone button; the automatic priority
    // budget pass (stage 2) is off here so these tests stay focused.
    await sql.insert(
        'app_settings', {'key': 'priority_scheduling', 'value': '0'});
  }

  test('postpone moves lowest-priority countable work off today', () async {
    await gc.addGoal(
      goal('high', target: 4).copyWith(minutesPerUnit: 30, priority: 1),
    );
    await gc.addGoal(
      goal('low', target: 4).copyWith(minutesPerUnit: 30, priority: 9),
    );
    // Both plan 2 pages x 30 min = 60 min each today; budget 90 fits one.
    await seedBudget('90');
    final moved = await ac.postponeLowPriorityForToday();
    expect(moved, ['low']);
    final lowActions = (await ar.getForGoal('low'))
        .where((a) => a.status == DailyActionStatus.planned)
        .toList();
    expect(lowActions.any((a) => a.actionDate == today), isFalse);
    expect(
      lowActions.fold<double>(0, (s, a) => s + a.plannedValue),
      4,
      reason: 'no work lost when moved',
    );
    final highToday = (await ar.getForGoal('high'))
        .where(
          (a) => a.actionDate == today && a.status == DailyActionStatus.planned,
        )
        .toList();
    expect(highToday, isNotEmpty);
    // Today now fits the budget.
    final workload = workloadForDay(
      await gr.getGoals(),
      await ar.getForDate(today),
      today,
    );
    expect(workload.exceeds(90), isFalse);
  });

  test('postpone keeps completed work in place', () async {
    await gc.addGoal(
      goal('a', target: 6).copyWith(minutesPerUnit: 60, priority: 5),
    );
    final todayActions = (await ar.getForGoal('a'))
        .where((a) => a.actionDate == today)
        .toList();
    await ar.complete(todayActions.first.id);
    await gc.addGoal(
      goal('b', target: 6).copyWith(minutesPerUnit: 60, priority: 1),
    );
    await seedBudget('60');
    final moved = await ac.postponeLowPriorityForToday();
    // Both goals move, lowest priority first: unit actions split 'a' into
    // per-page actions, so completing one page still leaves planned units
    // today, and 'a' (priority 5) moves before 'b' (priority 1).
    expect(moved, ['a', 'b']);
    final completed = (await ar.getForGoal('a')).where(
      (a) => a.actionDate == today && a.status == DailyActionStatus.completed,
    );
    expect(completed.length, 1);
    final aPlannedToday = (await ar.getForGoal('a')).where(
      (a) => a.actionDate == today && a.status == DailyActionStatus.planned,
    );
    expect(aPlannedToday, isEmpty);
    final bToday = (await ar.getForGoal('b')).where(
      (a) => a.actionDate == today && a.status == DailyActionStatus.planned,
    );
    expect(bToday, isEmpty);
  });

  test('postpone never moves habits and reports nothing movable', () async {
    await gc.addGoal(
      Goal(
        id: 'habit',
        title: 'habit',
        type: GoalType.recurring,
        startDate: today,
        endDate: today.add(const Duration(days: 4)),
        frequency: 2,
        period: GoalPeriod.daily,
        durationMinutes: 60,
        priority: 9,
      ),
    );
    await gc.addGoal(
      goal('past-deadline', end: 0, target: 2).copyWith(minutesPerUnit: 60),
    );
    await seedBudget('30');
    final before = await ar.getForGoal('habit');
    final moved = await ac.postponeLowPriorityForToday();
    // The habit is not countable-movable, and the goal ending today cannot
    // start tomorrow, so nothing moves.
    expect(moved, isEmpty);
    expect((await ar.getForGoal('habit')).length, before.length);
  });

  test('postpone without a budget does nothing', () async {
    await gc.addGoal(goal('g', target: 4).copyWith(minutesPerUnit: 60));
    final before = await ar.getForGoal('g');
    final moved = await ac.postponeLowPriorityForToday();
    expect(moved, isEmpty);
    expect((await ar.getForGoal('g')).length, before.length);
  });
}
