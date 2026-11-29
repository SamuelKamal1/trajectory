import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';

/// Regression: after "move off today", a manual progress edit and an Undo of
/// the one completed lesson must restore only that lesson, not rebuild a full
/// day of lessons the user deliberately moved away.
void main() {
  final now = DateTime.now();
  final today = DateTime.utc(now.year, now.month, now.day);

  for (final viaBudget in [true, false])
  test('undo after move-off restores only the undone lesson (budget pass: $viaBudget)', () async {
    SharedPreferences.setMockInitialValues({});
    final path = '/tmp/undo-move-${DateTime.now().microsecondsSinceEpoch}.db';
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
    await gr.saveGoal(
      Goal(
        id: 'c',
        title: 'C# Course',
        type: GoalType.quantitative,
        startDate: today.subtract(const Duration(days: 3)),
        deadline: today.add(const Duration(days: 12)),
        targetValue: 47,
        currentValue: 0,
        unit: 'lesson',
        splitUnits: true,
        dailyCap: 4,
        minutesPerUnit: 30,
      ),
    );
    await gc.loadGoals();
    await ac.loadToday();
    final sql = await db.database;
    Future<List<String>> todayStatuses() async => (await sql.query(
      'daily_actions',
      where: 'goal_id = ? AND action_date = ?',
      whereArgs: ['c', today.toIso8601String()],
    )).map((r) => r['status'] as String).toList()..sort();

    final first = ac.state.actions.firstWhere((a) => a.actionDate == today);
    await ac.completeAction(first.id);
    if (viaBudget) {
      await sql.insert('app_settings', {'key': 'daily_minutes', 'value': '60'});
      expect(await ac.postponeLowPriorityForToday(), isNotEmpty);
    } else {
      // Same rows "move off today" leaves, without the budget setting.
      await sql.update(
        'daily_actions',
        {'status': 'rescheduled'},
        where: "goal_id = 'c' AND action_date = ? AND status = 'planned'",
        whereArgs: [today.toIso8601String()],
      );
      await ac.loadToday();
    }
    final before = await todayStatuses();
    expect(before.where((s) => s == 'completed'), hasLength(1));
    expect(before.where((s) => s == 'planned'), isEmpty);

    await gc.loadGoals();
    final cur = gc.state.goals.single.currentValue;
    await gc.updateProgress('c', cur + 1);
    await ac.recalculateGoal(gc.state.goals.single);
    await ac.undoAction(first.id);
    await ac.loadToday();

    final after = await todayStatuses();
    expect(after.where((s) => s == 'planned'), hasLength(1));
    expect(
      after.where((s) => s == 'rescheduled'),
      hasLength(before.where((s) => s == 'rescheduled').length),
    );
    expect(after.where((s) => s == 'completed'), isEmpty);
  });
}
