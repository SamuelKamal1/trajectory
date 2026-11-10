import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';

import '../database/goal_database.dart';

abstract interface class DailyActionRepository {
  Future<List<DailyAction>> getForDate(DateTime date);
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
  Future<void> complete(String id, {DateTime? completedAt});
  Future<void> undo(String id);
  Future<void> skip(String id);
}

class SqliteDailyActionRepository implements DailyActionRepository {
  SqliteDailyActionRepository({GoalDatabase? database})
    : _databaseProvider = database ?? GoalDatabase();

  final GoalDatabase _databaseProvider;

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
        final existing = await transaction.query(
          'daily_actions',
          columns: ['id'],
          where: 'goal_id = ? AND action_date = ?',
          whereArgs: [action.goalId, _dateValue(action.actionDate)],
          limit: 1,
        );
        if (existing.isNotEmpty) {
          continue;
        }
        await transaction.insert('daily_actions', action.toMap());
        inserted++;
      }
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
      await transaction.delete(
        'daily_actions',
        where: 'goal_id = ? AND action_date >= ? AND status != ?',
        whereArgs: [goalId, _dateValue(normalizedDate), 'completed'],
      );
      for (final action in actions) {
        if (action.actionDate.isBefore(normalizedDate)) {
          continue;
        }
        final existing = await transaction.query(
          'daily_actions',
          columns: ['id'],
          where: 'id = ?',
          whereArgs: [action.id],
          limit: 1,
        );
        if (existing.isEmpty) {
          await transaction.insert('daily_actions', action.toMap());
        }
      }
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
      if (action.status == DailyActionStatus.completed) {
        return;
      }
      final completed = action.complete(completedAt: completedAt);
      await transaction.update(
        'daily_actions',
        completed.toMap(),
        where: 'id = ?',
        whereArgs: [id],
      );
      await _adjustGoalProgress(
        transaction,
        goalId: action.goalId,
        delta: completed.plannedValue - action.completedValue,
      );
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
      await transaction.update(
        'daily_actions',
        action.undo().toMap(),
        where: 'id = ?',
        whereArgs: [id],
      );
      await _adjustGoalProgress(
        transaction,
        goalId: action.goalId,
        delta: -action.completedValue,
      );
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
      if (action.status == DailyActionStatus.skipped) {
        return;
      }
      await transaction.update(
        'daily_actions',
        action.skip().toMap(),
        where: 'id = ?',
        whereArgs: [id],
      );
      if (action.completedValue > 0) {
        await _adjustGoalProgress(
          transaction,
          goalId: action.goalId,
          delta: -action.completedValue,
        );
      }
    });
  }

  Future<void> _adjustGoalProgress(
    DatabaseExecutor database, {
    required String goalId,
    required double delta,
  }) async {
    final changed = await database.rawUpdate(
      'UPDATE goals SET current_value = current_value + ?, updated_at = ? '
      'WHERE id = ?',
      [delta, DateTime.now().toUtc().toIso8601String(), goalId],
    );
    if (changed == 0) {
      throw StateError('Goal not found: $goalId');
    }
  }

  DateTime _calendarDate(DateTime value) {
    return DateTime.utc(value.year, value.month, value.day);
  }

  String _dateValue(DateTime value) => value.toIso8601String();
}
