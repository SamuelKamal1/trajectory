import '../../domain/services/skip_planning_service.dart';
import 'package:trajectory/features/Goals/domain/services/unit_action_splitter.dart';
import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';

import '../database/goal_database.dart';

abstract interface class DailyActionRepository {
  Future<List<DailyAction>> getForDate(DateTime date);
  Future<List<DailyAction>> getForGoal(String goalId);
  Future<int> deleteForGoal(String goalId);
  Future<List<DailyAction>> getForDateRange(
    DateTime startDate,
    DateTime endDate,
  );
  Future<DailyAction?> getById(String id);
  Future<void> save(DailyAction action);
  Future<void> update(DailyAction action);
  Future<void> delete(String id);
  Future<int> generateMissing(Iterable<DailyAction> actions);
  Future<void> replaceFuture(
    String goalId,
    DateTime fromDate,
    Iterable<DailyAction> actions,
  );
  Future<int> markMissedBefore(DateTime date);
  Future<int> countBefore(DateTime date);
  Future<void> complete(String id, {DateTime? completedAt});
  Future<void> undo(String id);
  Future<void> skip(String id);
}

class SqliteDailyActionRepository implements DailyActionRepository {
  SqliteDailyActionRepository({GoalDatabase? database})
    : _databaseProvider = database ?? GoalDatabase();

  final GoalDatabase _databaseProvider;
  Future<Database> get database => _db;

  Future<Database> get _db => _databaseProvider.database;

  @override
  Future<List<DailyAction>> getForDate(DateTime date) async {
    final normalizedDate = _calendarDate(date);
    final rows = await (await _db).query(
      'daily_actions',
      where: 'action_date = ?',
      whereArgs: [_dateValue(normalizedDate)],
      orderBy: 'action_date ASC, id ASC',
    );
    return rows.map(DailyAction.fromMap).toList();
  }

  @override
  Future<List<DailyAction>> getForGoal(String goalId) async {
    final rows = await (await _db).query(
      'daily_actions',
      where: 'goal_id = ?',
      whereArgs: [goalId],
      orderBy: 'action_date ASC, id ASC',
    );
    return rows.map(DailyAction.fromMap).toList();
  }

  @override
  Future<int> deleteForGoal(String goalId) async {
    return (await _db).delete(
      'daily_actions',
      where: 'goal_id = ?',
      whereArgs: [goalId],
    );
  }

  @override
  Future<List<DailyAction>> getForDateRange(
    DateTime startDate,
    DateTime endDate,
  ) async {
    final start = _calendarDate(startDate);
    final end = _calendarDate(endDate);
    if (end.isBefore(start)) {
      throw ArgumentError('End date cannot be before the start date');
    }
    final rows = await (await _db).query(
      'daily_actions',
      where: 'action_date BETWEEN ? AND ?',
      whereArgs: [_dateValue(start), _dateValue(end)],
      orderBy: 'action_date ASC, id ASC',
    );
    return rows.map(DailyAction.fromMap).toList();
  }

  @override
  Future<DailyAction?> getById(String id) async {
    final rows = await (await _db).query(
      'daily_actions',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : DailyAction.fromMap(rows.first);
  }

  @override
  Future<void> save(DailyAction action) async {
    await (await _db).insert(
      'daily_actions',
      action.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  @override
  Future<void> update(DailyAction action) async {
    final changed = await (await _db).update(
      'daily_actions',
      action.toMap(),
      where: 'id = ?',
      whereArgs: [action.id],
    );
    if (changed == 0) {
      throw StateError('Daily action not found: ${action.id}');
    }
  }

  @override
  Future<void> delete(String id) async {
    await (await _db).delete('daily_actions', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<int> generateMissing(Iterable<DailyAction> actions) async {
    final database = await _db;
    var inserted = 0;
    await database.transaction((transaction) async {
      for (final action in actions) {
        // Any existing row id (planned, completed or skipped) means this
        // slot is already represented; skipped rows own their slot because
        // the skip replan already redistributed that work.
        final rowId = await transaction.insert(
          'daily_actions',
          action.toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
        if (rowId > 0) {
          inserted++;
        }
      }
      await splitPendingUnitActions(transaction);
    });
    return inserted;
  }

  @override
  Future<void> replaceFuture(
    String goalId,
    DateTime fromDate,
    Iterable<DailyAction> actions,
  ) async {
    final database = await _db;
    final normalizedDate = _calendarDate(fromDate);
    await database.transaction((transaction) async {
      final goalRows = await transaction.query(
        'goals',
        where: 'id = ?',
        whereArgs: [goalId],
      );
      if (goalRows.isNotEmpty &&
          goalRows.single['type'] == GoalType.quantitative.value) {
        await transaction.update(
          'daily_actions',
          {'status': 'rescheduled'},
          where:
              "goal_id = ? AND action_date < ? AND status IN ('planned', 'missed')",
          whereArgs: [goalId, _dateValue(_calendarDate(DateTime.now()))],
        );
      }
      // Today's rescheduled rows are the "moved off today" decision. Keep
      // them: deleting them lets the next replan rebuild the moved lessons.
      await transaction.delete(
        'daily_actions',
        where:
            "goal_id = ? AND action_date >= ? AND status NOT IN (?, 'skipped') "
            "AND NOT (status = 'rescheduled' AND action_date = ?)",
        whereArgs: [
          goalId,
          _dateValue(normalizedDate),
          'completed',
          _dateValue(_calendarDate(DateTime.now())),
        ],
      );
      for (final action in actions) {
        if (action.actionDate.isBefore(normalizedDate)) {
          continue;
        }
        await insertRegeneratedAction(transaction, action.toMap());
      }
      await splitPendingUnitActions(transaction);
    });
  }

  @override
  Future<int> markMissedBefore(DateTime date) async {
    final normalizedDate = _calendarDate(date);
    final database = await _db;
    return database.update(
      'daily_actions',
      {
        'status': DailyActionStatus.missed.value,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'action_date < ? AND status = ?',
      whereArgs: [_dateValue(normalizedDate), DailyActionStatus.planned.value],
    );
  }

  @override
  Future<int> countBefore(DateTime date) async {
    final normalizedDate = _calendarDate(date);
    final rows = await (await _db).rawQuery(
      "SELECT COUNT(*) AS count FROM daily_actions WHERE action_date < ? AND status IN ('planned', 'missed')",
      [_dateValue(normalizedDate)],
    );
    return (rows.first['count'] as num?)?.toInt() ?? 0;
  }

  @override
  Future<void> complete(String id, {DateTime? completedAt}) async {
    final database = await _db;
    await database.transaction((transaction) async {
      final rows = await transaction.query(
        'daily_actions',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError('Daily action not found: $id');
      }
      final action = DailyAction.fromMap(rows.first);
      if (action.completedValue > 0 && rows.first['progress_credit'] == null) {
        throw StateError('legacyCreditUnknown');
      }

      final goalRows = await transaction.query(
        'goals',
        where: 'id = ?',
        whereArgs: [action.goalId],
      );
      if (goalRows.isEmpty || goalRows.single['needs_review'] == 1) {
        throw StateError('progressNeedsReview');
      }
      if (goalRows.single['status'] != GoalStatus.active.value) {
        throw StateError('goalNotActive');
      }
      final cap = (goalRows.single['daily_cap'] as num?)?.toDouble();
      if (cap != null && action.plannedValue > cap + .000001) {
        throw StateError('planChanged');
      }
      final weekdays =
          (jsonDecode(goalRows.single['available_weekdays'] as String? ?? '[]')
                  as List)
              .cast<int>();
      if (weekdays.isNotEmpty &&
          !weekdays.contains(action.actionDate.weekday)) {
        throw StateError('planChanged');
      }
      if ((action.status == DailyActionStatus.skipped ||
          action.status == DailyActionStatus.rescheduled)) {
        throw StateError(
          'Action was skipped or rescheduled. Refresh the plan.',
        );
      }
      if (action.status == DailyActionStatus.completed) {
        return;
      }
      final completed = action.complete(completedAt: completedAt);
      final credit = await _adjustGoalProgress(
        transaction,
        goalId: action.goalId,
        delta: completed.plannedValue - action.completedValue,
      );
      await transaction.update(
        'daily_actions',
        {...completed.toMap(), 'progress_credit': credit},
        where: 'id = ?',
        whereArgs: [id],
      );
      await _completeRecurringIfDone(transaction, goalRows.single);
    });
  }

  @override
  Future<void> undo(String id) async {
    final database = await _db;
    await database.transaction((transaction) async {
      final rows = await transaction.query(
        'daily_actions',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError('Daily action not found: $id');
      }
      final action = DailyAction.fromMap(rows.first);
      if (action.completedValue == 0) {
        return;
      }
      if (rows.first['progress_credit'] == null) {
        throw StateError('legacyCreditUnknown');
      }
      await transaction.update(
        'daily_actions',
        {...action.undo().toMap(), 'progress_credit': 0},
        where: 'id = ?',
        whereArgs: [id],
      );
      var credit = (rows.first['progress_credit'] as num?)?.toDouble() ?? 0;
      if (credit == 0) {
        // A manual progress edit zeroes every row's credit. Undoing a lesson
        // that was completed must still take that lesson off the progress
        // (never below zero).
        final goalRows = await transaction.query(
          'goals',
          columns: ['current_value'],
          where: 'id = ?',
          whereArgs: [action.goalId],
        );
        final current = goalRows.isEmpty
            ? 0.0
            : (goalRows.single['current_value'] as num).toDouble();
        credit = action.completedValue < current
            ? action.completedValue
            : current;
      }
      await _adjustGoalProgress(
        transaction,
        goalId: action.goalId,
        delta: -credit,
      );
      await _reopenRecurringOnUndo(transaction, action.goalId);
    });
  }

  @override
  Future<void> skip(String id) async {
    final database = await _db;
    await database.transaction((transaction) async {
      final rows = await transaction.query(
        'daily_actions',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError('Daily action not found: $id');
      }
      final action = DailyAction.fromMap(rows.first);
      if (action.completedValue > 0 && rows.first['progress_credit'] == null) {
        throw StateError('legacyCreditUnknown');
      }
      if ((action.status == DailyActionStatus.skipped ||
          action.status == DailyActionStatus.rescheduled)) {
        return;
      }
      await transaction.update(
        'daily_actions',
        {...action.skip().toMap(), 'progress_credit': 0},
        where: 'id = ?',
        whereArgs: [id],
      );
      if (action.completedValue > 0) {
        await _adjustGoalProgress(
          transaction,
          goalId: action.goalId,
          delta: -((rows.first['progress_credit'] as num?)?.toDouble() ?? 0),
        );
      }
    });
  }

  /// Preview is advisory. Commit recalculates inside one database transaction.
  Future<SkipPlan?> previewSkip(String id, {bool undo = false}) async {
    final db = await _db;
    return _skipPlan(db, id, undo: undo);
  }

  Future<SkipPlan?> _skipPlan(
    DatabaseExecutor db,
    String id, {
    required bool undo,
  }) async {
    final rows = await db.query(
      'daily_actions',
      where: 'id=?',
      whereArgs: [id],
    );
    if (rows.isEmpty) throw StateError('planChanged');
    final action = DailyAction.fromMap(rows.single);
    if (undo
        ? action.status != DailyActionStatus.skipped
        : (action.status != DailyActionStatus.planned &&
              action.status != DailyActionStatus.missed)) {
      throw StateError('planChanged');
    }
    final goals = await db.query(
      'goals',
      where: 'id=?',
      whereArgs: [action.goalId],
    );
    if (goals.isEmpty) throw StateError('planChanged');
    final goal = Goal.fromMap(goals.single);
    if (goal.needsReview) throw StateError('progressNeedsReview');
    if (goal.status != GoalStatus.active) throw StateError('goalNotActive');
    if (goal.type != GoalType.quantitative) return null;
    final all = (await db.query(
      'daily_actions',
      where: 'goal_id=?',
      whereArgs: [goal.id],
    )).map(DailyAction.fromMap).toList();
    return const SkipPlanningService().calculate(
      goal: goal,
      actions: all,
      changed: undo ? action.undo() : action.skip(),
      today: DateTime.now(),
    );
  }

  Future<void> setSkippedWithPlan(
    String id, {
    required bool undo,
    String? approvedEnd,
  }) async {
    final db = await _db;
    await db.transaction((tx) async {
      final plan = await _skipPlan(tx, id, undo: undo);
      if (plan != null &&
          plan.extendsDeadline &&
          (plan.goal.deadline ?? plan.goal.endDate)!.toIso8601String() !=
              approvedEnd) {
        throw StateError('skipExtensionRequired');
      }
      final rows = await tx.query(
        'daily_actions',
        where: 'id=?',
        whereArgs: [id],
      );
      final original = DailyAction.fromMap(rows.single);
      var changed = undo ? original.undo() : original.skip();
      final now = DateTime.now();
      final today = DateTime.utc(now.year, now.month, now.day);
      if (undo && original.actionDate.isBefore(today) && plan == null) {
        final map = changed.toMap()..['status'] = 'missed';
        changed = DailyAction.fromMap(map);
      }
      await tx.update(
        'daily_actions',
        {...changed.toMap(), 'progress_credit': 0},
        where: 'id=?',
        whereArgs: [id],
      );
      if (plan == null) return;
      await tx.update(
        'goals',
        plan.goal.toMap(),
        where: 'id=?',
        whereArgs: [plan.goal.id],
      );
      await tx.update(
        'daily_actions',
        {'status': 'rescheduled'},
        where: "goal_id=? AND action_date<? AND status IN ('planned','missed')",
        whereArgs: [plan.goal.id, today.toIso8601String()],
      );
      await tx.delete(
        'daily_actions',
        where:
            "goal_id=? AND action_date>=? AND status NOT IN ('completed','skipped')",
        whereArgs: [plan.goal.id, plan.fromDate.toIso8601String()],
      );
      for (final a in plan.actions) {
        await insertRegeneratedAction(tx, a.toMap());
      }
      await splitPendingUnitActions(tx);
    });
  }

  Future<double> _adjustGoalProgress(
    DatabaseExecutor database, {
    required String goalId,
    required double delta,
  }) async {
    final rows = await database.query(
      'goals',
      where: 'id = ?',
      whereArgs: [goalId],
    );
    if (rows.isEmpty) throw StateError('Goal not found: $goalId');
    final row = rows.single;
    final old = (row['current_value'] as num).toDouble();
    final target = (row['target_value'] as num?)?.toDouble();
    final rounded = ((old + delta) * 100).round() / 100;
    if (rounded < 0 || (target != null && rounded > target)) {
      throw StateError(
        'Plan changed. Refresh the goal before recording this action.',
      );
    }
    final next = rounded;
    final type = row['type'];
    var status = row['status'];
    if (type == GoalType.quantitative.value &&
        target != null &&
        (status == GoalStatus.active.value ||
            status == GoalStatus.completed.value)) {
      status = next >= target
          ? GoalStatus.completed.value
          : GoalStatus.active.value;
    }
    await database.update(
      'goals',
      {
        'current_value': next,
        'status': status,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [goalId],
    );
    return next - old;
  }

  /// Recurring goals finish when their last planned action is done:
  /// once no planned, missed or rescheduled actions remain, the goal
  /// itself becomes completed, mirroring quantitative goals reaching
  /// their target. A habit with no end date never finishes that way: its
  /// rolling window only runs out until the next refresh, which is not the
  /// habit ending.
  Future<void> _completeRecurringIfDone(
    DatabaseExecutor database,
    Map<String, Object?> goalRow,
  ) async {
    if (goalRow['type'] != GoalType.recurring.value) return;
    if (goalRow['end_date'] == null) return;
    if (goalRow['status'] != GoalStatus.active.value) return;
    final remaining = await database.rawQuery(
      "SELECT COUNT(*) AS open_count FROM daily_actions "
      "WHERE goal_id = ? AND status IN ('planned','missed','rescheduled')",
      [goalRow['id']],
    );
    if (((remaining.first['open_count'] as num?) ?? 0).toInt() > 0) return;
    await database.update(
      'goals',
      {
        'status': GoalStatus.completed.value,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [goalRow['id']],
    );
  }

  /// Undoing an action on a completed recurring goal reopens it, the
  /// same way undoing progress reopens a completed quantitative goal.
  Future<void> _reopenRecurringOnUndo(
    DatabaseExecutor database,
    String goalId,
  ) async {
    final rows = await database.query(
      'goals',
      where: 'id = ?',
      whereArgs: [goalId],
    );
    if (rows.isEmpty) return;
    final row = rows.single;
    if (row['type'] != GoalType.recurring.value) return;
    if (row['status'] != GoalStatus.completed.value) return;
    // A habit whose end date has passed stays finished: undoing one of its
    // sessions changes its adherence, not the fact that it ended.
    final endDate = DateTime.tryParse('${row['end_date'] ?? ''}');
    if (endDate != null) {
      final now = DateTime.now();
      final today = DateTime.utc(now.year, now.month, now.day);
      if (_calendarDate(endDate).isBefore(today)) return;
    }
    await database.update(
      'goals',
      {
        'status': GoalStatus.active.value,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [goalId],
    );
  }

  /// Last day that already has a row for [goalId], or null when it has none.
  /// One indexed lookup, so a refresh can tell whether a rolling window is
  /// still long enough without reading the goal's history.
  Future<DateTime?> lastPlannedDate(String goalId) async {
    final rows = await (await _db).rawQuery(
      'SELECT MAX(action_date) AS last_date FROM daily_actions '
      'WHERE goal_id = ?',
      [goalId],
    );
    final value = rows.first['last_date'] as String?;
    return value == null ? null : DateTime.parse(value);
  }

  /// Only the skipped rows of [goalId]. The daily list keeps skips
  /// reversible, and reading every row the goal ever had to find a handful
  /// of them grows with the goal's age.
  Future<List<DailyAction>> getSkippedForGoal(String goalId) async {
    final rows = await (await _db).query(
      'daily_actions',
      where: 'goal_id = ? AND status = ?',
      whereArgs: [goalId, DailyActionStatus.skipped.value],
      orderBy: 'action_date ASC, id ASC',
    );
    return rows.map(DailyAction.fromMap).toList();
  }

  /// How many rows [goalId] has, and how many of them are still open
  /// (planned, missed or moved). Counts carry no row payload, so they stay
  /// cheap on a goal with years of history.
  Future<({int total, int open})> actionCounts(String goalId) async {
    final rows = await (await _db).rawQuery(
      "SELECT COUNT(*) AS total_count, "
      "SUM(CASE WHEN status IN ('planned','missed','rescheduled') "
      "THEN 1 ELSE 0 END) AS open_count "
      'FROM daily_actions WHERE goal_id = ?',
      [goalId],
    );
    final row = rows.first;
    return (
      total: ((row['total_count'] as num?) ?? 0).toInt(),
      open: ((row['open_count'] as num?) ?? 0).toInt(),
    );
  }

  DateTime _calendarDate(DateTime value) {
    return DateTime.utc(value.year, value.month, value.day);
  }

  String _dateValue(DateTime value) => value.toIso8601String();
}
