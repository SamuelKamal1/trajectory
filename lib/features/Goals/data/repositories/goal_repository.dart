import 'package:trajectory/features/Goals/data/models/models.dart';
import '../database/goal_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

abstract interface class GoalRepository {
  Future<List<Goal>> getGoals();
  Future<void> saveGoal(Goal goal);
  Future<void> deleteGoal(String id);
}

class SqliteGoalRepository implements GoalRepository {
  SqliteGoalRepository({GoalDatabase? database})
    : _databaseProvider = database ?? GoalDatabase();

  final GoalDatabase _databaseProvider;

  Future<Database> get _db => _databaseProvider.database;

  @override
  Future<List<Goal>> getGoals() async {
    final rows = await (await _db).query('goals', orderBy: 'created_at DESC');
    return rows.map(Goal.fromMap).toList();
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

  @override
  Future<void> deleteGoal(String id) async {
    await (await _db).delete('goals', where: 'id = ?', whereArgs: [id]);
  }
}
