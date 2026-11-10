import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class GoalDatabase {
  GoalDatabase({String? databasePath}) : _databasePath = databasePath;

  static const int version = 3;
  final String? _databasePath;
  Database? _database;

  Future<Database> get database async {
    final existingDatabase = _database;
    if (existingDatabase != null) {
      return existingDatabase;
    }

    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final databasePath =
        _databasePath ??
        path.join(await databaseFactory.getDatabasesPath(), 'trajectory.db');
    final database = await databaseFactory.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: version,
        onConfigure: (database) async {
          await database.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (database, version) async {
          await _createGoalsTable(database);
          await _createDailyActionsTable(database);
        },
        onUpgrade: (database, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await _createDailyActionsTable(database);
          }
          if (oldVersion < 3) {
            await _createIndexes(database);
          }
        },
      ),
    );
    _database = database;
    return database;
  }

  Future<void> close() async {
    final database = _database;
    _database = null;
    await database?.close();
  }

  static Future<void> _createGoalsTable(Database database) async {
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
  }

  static Future<void> _createDailyActionsTable(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS daily_actions (
        id TEXT PRIMARY KEY,
        goal_id TEXT NOT NULL,
        action_date TEXT NOT NULL,
        planned_value REAL NOT NULL,
        completed_value REAL NOT NULL DEFAULT 0,
        unit TEXT NOT NULL,
        status TEXT NOT NULL,
        completed_at TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (goal_id) REFERENCES goals(id) ON DELETE CASCADE,
        UNIQUE (goal_id, action_date)
      )
    ''');
    await _createIndexes(database);
  }

  static Future<void> _createIndexes(Database database) async {
    await database.execute(
      'CREATE INDEX IF NOT EXISTS idx_daily_actions_date '
      'ON daily_actions (action_date)',
    );
    await database.execute(
      'CREATE INDEX IF NOT EXISTS idx_daily_actions_goal_date '
      'ON daily_actions (goal_id, action_date)',
    );
  }
}
