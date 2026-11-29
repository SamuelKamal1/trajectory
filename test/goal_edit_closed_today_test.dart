import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/domain/models/daily_action.dart';
import 'package:trajectory/features/Goals/domain/models/daily_action_status.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';

/// Regression: editing a goal after undoing skips must not add extra
/// tasks to a today that already has completed actions. Skip/undo plan
/// around a "closed" today (they reserve today's open rows and replan
/// from tomorrow); the goal-edit path used to ignore that and re-deal
/// today a full fresh share, duplicating open tasks on Today.
void main() {
  test('goal edit after skip-undo keeps a closed today untouched', () async {
    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final path = '/tmp/closed-today-${now.microsecondsSinceEpoch}.db';
    final db = GoalDatabase(databasePath: path);
    final gr = SqliteGoalRepository(database: db);
    final ar = SqliteDailyActionRepository(database: db);
    final gc = GoalCubit(repository: gr, actionRepository: ar);
    final ac = DailyActionCubit(goalRepository: gr, actionRepository: ar);
    addTearDown(() async {
      await gc.close();
      await ac.close();
      await db.close();
      if (File(path).existsSync()) File(path).deleteSync();
    });

    // 8 pages over today+tomorrow, at most 4 per day: 4 tasks today.
    await gc.addGoal(
      Goal(
        id: 'g',
        title: 'Read',
        type: GoalType.quantitative,
        startDate: today,
        deadline: tomorrow,
        targetValue: 8,
        unit: 'pages',
        splitUnits: true,
        dailyCap: 4,
      ),
    );
    await ac.loadToday();
    expect(ac.state.errorMessage, isNull);

    Future<List<DailyAction>> todayRows() => ar.getForDate(today);
    Future<List<DailyAction>> openToday() async => (await todayRows())
        .where(
          (a) =>
              a.status == DailyActionStatus.planned ||
              a.status == DailyActionStatus.missed,
        )
        .toList();

    expect((await openToday()).length, 4, reason: '4 tasks planned today');

    // Complete 2, like he did.
    final initial = await openToday();
    await ac.completeAction(initial[0].id);
    await ac.completeAction(initial[1].id);
    expect(ac.state.errorMessage, isNull);
    expect((await openToday()).length, 2, reason: '2 tasks left today');

    // Skip the 2 left, approving the deadline extension when asked.
    for (final a in await openToday()) {
      final plan = await ac.previewSkip(a.id);
      final approvedEnd = (plan?.extendsDeadline ?? false)
          ? (plan!.goal.deadline ?? plan.goal.endDate)!.toIso8601String()
          : null;
      await ac.skipAction(a.id, approvedEnd: approvedEnd);
      expect(ac.state.errorMessage, isNull);
    }
    final extended = (await gr.getGoals()).single;
    expect(
      extended.deadline!.isAfter(tomorrow),
      isTrue,
      reason: 'the skip extended the deadline',
    );

    // Undo both skips: 2 open tasks back on today.
    final skipped = (await todayRows())
        .where((a) => a.status == DailyActionStatus.skipped)
        .toList();
    expect(skipped.length, 2);
    for (final a in skipped) {
      await ac.undoSkip(a.id);
      expect(ac.state.errorMessage, isNull);
    }
    expect((await openToday()).length, 2, reason: 'undo restored 2 tasks');

    // Set the deadline back to the original date, like he did.
    await gc.updateGoal(extended.copyWith(deadline: tomorrow));
    expect(gc.state.errorMessage, isNull);

    final rows = await todayRows();
    final completedToday = rows
        .where((a) => a.status == DailyActionStatus.completed)
        .length;
    final open = await openToday();
    expect(completedToday, 2, reason: 'completed rows are untouched');
    expect(
      open.length,
      2,
      reason: 'no extra tasks are dealt onto a closed today',
    );
    expect(
      open.fold<double>(0, (s, a) => s + a.plannedValue - a.completedValue),
      2,
      reason: 'the 2 pages he still owes today, not a fresh share',
    );
    final tomorrowValue = (await ar.getForDate(tomorrow))
        .where((a) => a.status == DailyActionStatus.planned)
        .fold<double>(0, (s, a) => s + a.plannedValue);
    expect(tomorrowValue, 4, reason: 'the rest lands on tomorrow, within cap');
  });
}
