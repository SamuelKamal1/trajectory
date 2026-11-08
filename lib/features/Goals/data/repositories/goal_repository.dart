import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';

abstract interface class GoalRepository {
  Future<List<Goal>> getGoals();
  Future<void> saveGoal(Goal goal);
  Future<void> deleteGoal(String id);
}

class SqliteGoalRepository implements GoalRepository {
  Database? _database;

  Future<Database> get _db async {
    final existingDatabase = _database;
    if (existingDatabase != null) {
      return existingDatabase;
    }

    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final databasesPath = await databaseFactory.getDatabasesPath();
    final database = await databaseFactory.openDatabase(
      path.join(databasesPath, 'trajectory.db'),
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (database, version) async {
          await database.execute('''
            CREATE TABLE goals (
              id TEXT PRIMARY KEY,
              title TEXT NOT NULL,
              description TEXT,
              type TEXT NOT NULL,
              category TEXT,
              start_date TEXT NOT NULL,
              deadline TEXT,
              end_date TEXT,
              target_value REAL,
              current_value REAL NOT NULL DEFAULT 0,
              unit TEXT,
              frequency INTEGER,
              period TEXT,
              duration_minutes INTEGER,
              status TEXT NOT NULL,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL
            )
          ''');
        },
      ),
    );
    _database = database;
    return database;
  }

  @override
  Future<List<Goal>> getGoals() async {
    final rows = await (await _db).query('goals', orderBy: 'created_at DESC');
    return rows.map(Goal.fromMap).toList();
  }

  @override
  Future<void> saveGoal(Goal goal) async {
    await (await _db).insert(
      'goals',
      goal.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteGoal(String id) async {
    await (await _db).delete('goals', where: 'id = ?', whereArgs: [id]);
  }
}
