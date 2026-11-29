import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trajectory/core/backup/backup_service.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';
import 'package:trajectory/features/Goals/domain/services/priority_scheduling_service.dart';

void main() {
  late String path;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    path =
        '${Directory.systemTemp.path}/split-flag-${DateTime.now().microsecondsSinceEpoch}.db';
  });
  tearDown(() {
    if (File(path).existsSync()) File(path).deleteSync();
  });

  test(
    'v7 database migrates once: old list units get the flag, others not',
    () async {
      sqfliteFfiInit();
      final old = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 7,
          onCreate: (d, v) async {
            await d.execute(
              "CREATE TABLE goals (id TEXT PRIMARY KEY,title TEXT NOT NULL,description TEXT,type TEXT NOT NULL,category TEXT,start_date TEXT NOT NULL,deadline TEXT,end_date TEXT,target_value REAL,current_value REAL NOT NULL DEFAULT 0,needs_review INTEGER NOT NULL DEFAULT 0,unit TEXT,frequency INTEGER,period TEXT,duration_minutes INTEGER,available_weekdays TEXT NOT NULL DEFAULT '[]',daily_cap REAL,minutes_per_unit REAL,priority INTEGER NOT NULL DEFAULT 0,status TEXT NOT NULL,created_at TEXT NOT NULL,updated_at TEXT NOT NULL)",
            );
            await d.execute(
              'CREATE TABLE daily_actions (id TEXT PRIMARY KEY, goal_id TEXT NOT NULL,action_date TEXT NOT NULL,planned_value REAL NOT NULL,completed_value REAL NOT NULL DEFAULT 0,progress_credit REAL,unit TEXT NOT NULL,status TEXT NOT NULL,completed_at TEXT,created_at TEXT NOT NULL,updated_at TEXT NOT NULL,FOREIGN KEY (goal_id) REFERENCES goals(id) ON DELETE CASCADE)',
            );
          },
        ),
      );
      final units = {
        'lesson': 'Lessons ',
        'ar': 'دروس',
        'video': 'videos',
        'km': 'km',
        'arvid': 'فيديو',
      };
      for (final e in units.entries) {
        final map = Goal(
          id: e.key,
          title: e.key,
          type: GoalType.quantitative,
          startDate: DateTime.utc(2026, 1, 1),
          deadline: DateTime.utc(2026, 1, 3),
          targetValue: 3,
          unit: e.value,
        ).toMap()..remove('split_units');
        await old.insert('goals', map);
      }
      await old.close();

      final db = GoalDatabase(databasePath: path);
      final goals = {
        for (final g in await SqliteGoalRepository(database: db).getGoals())
          g.id: g.splitUnits,
      };
      expect(goals, {
        'lesson': true,
        'ar': true,
        'video': false,
        'km': false,
        'arvid': false,
      });
      await db.close();
      // Reopening runs no migration again, flags stay as stored.
      final again = GoalDatabase(databasePath: path);
      final repo = SqliteGoalRepository(database: again);
      await repo.saveGoal(
        (await repo.getGoals())
            .firstWhere((g) => g.id == 'video')
            .copyWith(splitUnits: true),
      );
      await again.close();
      final third = GoalDatabase(databasePath: path);
      final flags = {
        for (final g in await SqliteGoalRepository(database: third).getGoals())
          g.id: g.splitUnits,
      };
      expect(flags['video'], true);
      expect(flags['km'], false);
      await third.close();
    },
  );

  test(
    'a fresh database has the column and new goals default to off',
    () async {
      final db = GoalDatabase(databasePath: path);
      final repo = SqliteGoalRepository(database: db);
      await repo.saveGoal(
        Goal(
          id: 'n',
          title: 'n',
          type: GoalType.quantitative,
          startDate: DateTime.utc(2026, 1, 1),
          deadline: DateTime.utc(2026, 1, 3),
          targetValue: 3,
          unit: 'pages',
        ),
      );
      expect((await repo.getGoals()).single.splitUnits, false);
      await db.close();
    },
  );

  test(
    'old backup without the flag imports; new backup round-trips it',
    () async {
      final db = GoalDatabase(databasePath: path);
      final goals = SqliteGoalRepository(database: db);
      final actions = SqliteDailyActionRepository(database: db);
      final service = BackupService(
        goalRepository: goals,
        actionRepository: actions,
      );
      Map<String, Object?> g(String id, String unit) => Goal(
        id: id,
        title: id,
        type: GoalType.quantitative,
        startDate: DateTime.utc(2026, 1, 1),
        deadline: DateTime.utc(2026, 1, 3),
        targetValue: 3,
        unit: unit,
      ).toMap()..remove('split_units');
      final oldBackup = jsonEncode({
        'format': BackupService.formatName,
        'version': BackupService.currentVersion,
        'exportedAt': DateTime.utc(2026).toIso8601String(),
        'goals': [g('a', 'pages'), g('b', 'videos')],
        'dailyActions': <Object?>[],
      });
      await service.importJson(oldBackup);
      var flags = {for (final x in await goals.getGoals()) x.id: x.splitUnits};
      expect(flags, {'a': true, 'b': false});

      await goals.saveGoal(
        (await goals.getGoals())
            .firstWhere((x) => x.id == 'b')
            .copyWith(splitUnits: true),
      );
      final exported = await service.exportJson();
      final exportedGoals = (jsonDecode(exported)['goals'] as List)
          .cast<Map<String, dynamic>>();
      expect(exportedGoals.every((m) => m.containsKey('split_units')), true);
      await goals.deleteGoal('a');
      await goals.deleteGoal('b');
      await service.importJson(exported);
      flags = {for (final x in await goals.getGoals()) x.id: x.splitUnits};
      expect(flags, {'a': true, 'b': true});
      await db.close();
    },
  );

  test('scheduler keeps whole units only when the goal splits units', () {
    SchedulableGoal goal(bool split) => SchedulableGoal(
      id: 'g',
      title: 'g',
      startDate: DateTime.utc(2026, 1, 1),
      endDate: DateTime.utc(2026, 1, 3),
      remainingUnits: 3,
      unit: 'videos',
      splitUnits: split,
    );
    expect(goal(true).isCountable, true);
    expect(goal(false).isCountable, false);
    expect(
      SchedulableGoal(
        id: 'g',
        title: 'g',
        startDate: DateTime.utc(2026, 1, 1),
        endDate: DateTime.utc(2026, 1, 3),
        remainingUnits: 3,
        unit: 'pages',
      ).isCountable,
      false,
    );
  });
}
