import 'package:trajectory/features/Goals/domain/services/unit_action_splitter.dart';
import 'package:sqflite/sqflite.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import '../database/goal_database.dart';

abstract interface class GoalRepository {
  Future<List<Goal>> getGoals();
  Future<void> saveGoal(Goal goal);
  Future<void> deleteGoal(String id);
}

class SqliteGoalRepository implements GoalRepository {
  SqliteGoalRepository({GoalDatabase? database})
    : _databaseProvider = database ?? GoalDatabase();

  final GoalDatabase _databaseProvider;
  Future<Database> get database => _db;

  Future<Database> get _db => _databaseProvider.database;

  @override
  Future<List<Goal>> getGoals() async {
    final rows = await (await _db).query('goals', orderBy: 'created_at DESC');
    final goals = rows.map(Goal.fromMap).toList();
    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final result = <Goal>[];
    for (final goal in goals) {
      if (goal.type != GoalType.recurring || goal.needsReview) {
        result.add(goal);
        continue;
      }
      final plan = GoalPlanningService().planRecurring(
        goalId: goal.id,
        startDate: goal.startDate,
        endDate: goal.endDate!,
        frequency: goal.frequency!,
        period: goal.period!,
        durationMinutes: goal.durationMinutes,
        availableWeekdays: goal.availableWeekdays,
      );
      final due = plan.actions
          .where((a) => a.actionDate.isBefore(today))
          .toList();
      final completed = await (await _db).query(
        'daily_actions',
        where: "goal_id = ? AND action_date < ? AND status = 'completed'",
        whereArgs: [goal.id, today.toIso8601String()],
      );
      final value = due.isEmpty
          ? 1.0
          : (completed.length / due.length).clamp(0.0, 1.0).toDouble();
      result.add(goal.copyWith(adherenceRate: value));
    }
    return result;
  }

  @override
  Future<void> saveGoal(Goal goal) async {
    final database = await _db;
    final changed = await database.update(
      'goals',
      goal.toMap(),
      where: 'id = ?',
      whereArgs: [goal.id],
    );
    if (changed == 0) {
      await database.insert('goals', goal.toMap());
    }
  }

  Future<void> saveWithPlan(
    Goal goal, {
    List<DailyAction>? actions,
    bool replace = false,
    Goal? previous,
    DateTime? replaceFrom,
  }) async {
    final db = await database;
    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day).toIso8601String();
    // When today already has completed/skipped rows it stays untouched and
    // the replacement covers only tomorrow onwards.
    final replaceFromIso = (replaceFrom ?? DateTime.utc(now.year, now.month, now.day)).toIso8601String();
    await db.transaction((tx) async {
      final changed = await tx.update(
        'goals',
        goal.toMap(),
        where: 'id = ?',
        whereArgs: [goal.id],
      );
      if (changed == 0) await tx.insert('goals', goal.toMap());
      if (previous != null && previous.currentValue != goal.currentValue) {
        await tx.insert('progress_adjustments', {
          'goal_id': goal.id,
          'previous_value': previous.currentValue,
          'new_value': goal.currentValue,
          'was_unverified': 0,
          'created_at': now.toUtc().toIso8601String(),
        });
        await tx.update(
          'daily_actions',
          {'progress_credit': 0},
          where: 'goal_id = ?',
          whereArgs: [goal.id],
        );
      }
      if (replace) {
        if (goal.type == GoalType.quantitative) {
          await tx.update(
            'daily_actions',
            {'status': 'rescheduled'},
            where:
                "goal_id = ? AND action_date < ? AND status IN ('planned', 'missed')",
            whereArgs: [goal.id, today],
          );
        }
        await tx.delete(
          'daily_actions',
          where:
              "goal_id = ? AND action_date >= ? AND status NOT IN ('completed', 'skipped')",
          whereArgs: [goal.id, replaceFromIso],
        );
      }
      for (final action in actions ?? <DailyAction>[]) {
        if (replace) {
          if (action.actionDate.toIso8601String().compareTo(replaceFromIso) < 0) {
            continue;
          }
          await insertRegeneratedAction(tx, action.toMap());
        } else {
          await tx.insert(
            'daily_actions',
            action.toMap(),
            conflictAlgorithm: ConflictAlgorithm.abort,
          );
        }
      }
      await splitPendingUnitActions(tx);
    });
  }

  @override
  Future<void> deleteGoal(String id) async {
    await (await _db).delete('goals', where: 'id = ?', whereArgs: [id]);
  }
}
