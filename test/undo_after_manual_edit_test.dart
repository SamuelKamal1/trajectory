import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';

/// Undo of a completed lesson must lower the progress by that lesson, also
/// when the progress was edited manually after the lesson was completed.
void main() {
  final now = DateTime.now();
  final today = DateTime.utc(now.year, now.month, now.day);

  Future<void> scenario({
    required double start,
    required double? manualValue,
    required double expectedAfterUndo,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final path = '/tmp/undo-manual-${DateTime.now().microsecondsSinceEpoch}.db';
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
        currentValue: start,
        unit: 'lesson',
        splitUnits: true,
        dailyCap: 4,
        minutesPerUnit: 30,
      ),
    );
    await gc.loadGoals();
    await ac.loadToday();
    Future<double> progress() async => (await gr.getGoals()).single.currentValue;

    final lesson = ac.state.actions.firstWhere((a) => a.actionDate == today);
    await ac.completeAction(lesson.id);
    expect(await progress(), start + 1);
    if (manualValue != null) {
      await gc.loadGoals();
      await gc.updateProgress('c', manualValue);
      await ac.recalculateGoal(gc.state.goals.single);
      expect(await progress(), manualValue);
    }
    await ac.undoAction(lesson.id);
    expect(await progress(), expectedAfterUndo);
  }

  test('manual +1 then undo: 11 -> 12 -> undo -> 11', () async {
    await scenario(start: 10, manualValue: 12, expectedAfterUndo: 11);
  });

  test('control, no manual edit: 11 -> undo -> 10', () async {
    await scenario(start: 10, manualValue: null, expectedAfterUndo: 10);
  });

  test('undo never takes progress below zero', () async {
    await scenario(start: 0, manualValue: 0, expectedAfterUndo: 0);
  });
}
