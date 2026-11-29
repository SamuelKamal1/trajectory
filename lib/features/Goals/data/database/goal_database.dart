import 'dart:io' show Platform;
import 'dart:convert';

import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The unit names that were split into single actions before the per-goal
/// choice existed. Used only to migrate old data and old backups once.
bool legacySplitsUnit(String unit) => const {
  'page', 'pages', 'صفحة', 'صفحات', 'سؤال', 'أسئلة', 'اسئلة', 'question',
  'questions', 'درس', 'دروس', 'lesson', 'lessons', 'تمرين', 'تمارين',
  'exercise', 'exercises', 'فصل', 'فصول', 'chapter', 'chapters', 'كلمة',
  'كلمات', 'word', 'words',
}.contains(unit.trim().toLowerCase());

class GoalDatabase {
  GoalDatabase({String? databasePath}) : _databasePath = databasePath;

  static const int version = 8;
  final String? _databasePath;
  Database? _database;

  Future<Database> get database async {
    final existingDatabase = _database;
    if (existingDatabase != null) {
      return existingDatabase;
    }

    final factory = _resolveFactory();
    final databasePath =
        _databasePath ??
        path.join(await factory.getDatabasesPath(), 'trajectory.db');
    final database = await factory.openDatabase(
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
          if (oldVersion < 7) {
            await database.execute(
              "ALTER TABLE goals ADD COLUMN available_weekdays TEXT NOT NULL DEFAULT '[]'",
            );
            await database.execute(
              'ALTER TABLE goals ADD COLUMN daily_cap REAL',
            );
            await database.execute(
              'ALTER TABLE goals ADD COLUMN minutes_per_unit REAL',
            );
            await database.execute(
              'ALTER TABLE goals ADD COLUMN priority INTEGER NOT NULL DEFAULT 0',
            );
          }
          if (oldVersion < 8) {
            await database.execute(
              'ALTER TABLE goals ADD COLUMN split_units INTEGER NOT NULL DEFAULT 0',
            );
            // One-time: goals keep the behavior the old unit list gave them.
            final rows = await database.rawQuery(
              'SELECT id, unit FROM goals WHERE unit IS NOT NULL',
            );
            for (final row in rows) {
              if (legacySplitsUnit(row['unit'] as String)) {
                await database.update(
                  'goals',
                  {'split_units': 1},
                  where: 'id = ?',
                  whereArgs: [row['id']],
                );
              }
            }
          }
          if (oldVersion < 2) {
            await _createDailyActionsTable(database);
          }
          if (oldVersion < 3) {
            await _createIndexes(database);
          }
          if (oldVersion < 4) {
            final columns = await database.rawQuery(
              'PRAGMA table_info(daily_actions)',
            );
            if (!columns.any((c) => c['name'] == 'progress_credit')) {
              await database.execute(
                'ALTER TABLE daily_actions ADD COLUMN progress_credit REAL',
              );
            }

            // Credits predating explicit accounting are unknown. Keep historical
            // completion records but do not let undo subtract an unverified amount.
            await database.execute(
              'UPDATE daily_actions SET progress_credit = NULL',
            );
          }
          if (oldVersion < 6) {
            final goalColumns = await database.rawQuery(
              'PRAGMA table_info(goals)',
            );
            if (!goalColumns.any((c) => c['name'] == 'needs_review')) {
              await database.execute(
                'ALTER TABLE goals ADD COLUMN needs_review INTEGER NOT NULL DEFAULT 0',
              );
            }
          }
          if (oldVersion < 5 && oldVersion >= 2) {
            await database.execute(
              'ALTER TABLE daily_actions RENAME TO daily_actions_old',
            );
            await _createDailyActionsTable(database);
            await database.execute(
              'INSERT INTO daily_actions (id, goal_id, action_date, planned_value, completed_value, unit, status, completed_at, created_at, updated_at, progress_credit) SELECT id, goal_id, action_date, planned_value, completed_value, unit, status, completed_at, created_at, updated_at, progress_credit FROM daily_actions_old',
            );
            await database.execute('DROP TABLE daily_actions_old');
            await database.execute(
              "UPDATE daily_actions SET id = id || '-0' WHERE goal_id IN (SELECT id FROM goals WHERE type = 'habit')",
            );
            await _createIndexes(database);
          }
        },
      ),
    );
    await database.execute(
      'CREATE TABLE IF NOT EXISTS app_settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
    );
    await database.execute(
      'CREATE TABLE IF NOT EXISTS progress_adjustments (id INTEGER PRIMARY KEY AUTOINCREMENT, goal_id TEXT NOT NULL, previous_value REAL, new_value REAL NOT NULL, was_unverified INTEGER NOT NULL DEFAULT 0, created_at TEXT NOT NULL)',
    );
    await database.execute(
      'CREATE TABLE IF NOT EXISTS recovery_archive (id INTEGER PRIMARY KEY AUTOINCREMENT, saved_at TEXT NOT NULL, payload TEXT NOT NULL)',
    );
    await database.transaction((txn) async {
      final invalid = await txn.rawQuery(
        'SELECT * FROM goals WHERE current_value < 0 OR (target_value IS NOT NULL AND current_value > target_value)',
      );
      if (invalid.isNotEmpty) {
        final actions = await txn.query('daily_actions');
        await txn.insert('recovery_archive', {
          'saved_at': DateTime.now().toUtc().toIso8601String(),
          'payload': jsonEncode({'goals': invalid, 'dailyActions': actions}),
        });
        for (final row in invalid) {
          await txn.update(
            'goals',
            {'current_value': 0, 'needs_review': 1},
            where: 'id = ?',
            whereArgs: [row['id']],
          );
          await txn.update(
            'daily_actions',
            {'progress_credit': 0},
            where: 'goal_id = ?',
            whereArgs: [row['id']],
          );
        }
      }
    });
    _database = database;
    return database;
  }

  /// Android and iOS must use the sqflite plugin factory; the ffi factory
  /// only works on desktop and test VMs. The global [databaseFactory] is
  /// deliberately left untouched so other code keeps its own factory.
  DatabaseFactory _resolveFactory() {
    if (Platform.isAndroid || Platform.isIOS) {
      return databaseFactorySqflitePlugin;
    }
    sqfliteFfiInit();
    return databaseFactoryFfi;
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
        needs_review INTEGER NOT NULL DEFAULT 0,
        unit TEXT,
        frequency INTEGER,
        period TEXT,
        duration_minutes INTEGER,
        available_weekdays TEXT NOT NULL DEFAULT '[]',
        daily_cap REAL,
        minutes_per_unit REAL,
        priority INTEGER NOT NULL DEFAULT 0,
        split_units INTEGER NOT NULL DEFAULT 0,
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
        progress_credit REAL,
        unit TEXT NOT NULL,
        status TEXT NOT NULL,
        completed_at TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (goal_id) REFERENCES goals(id) ON DELETE CASCADE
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
