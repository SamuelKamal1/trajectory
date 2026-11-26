import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'dart:convert';
import 'package:trajectory/core/backup/backup_preferences.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/core/backup/backup_service.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';

void main() {
  late File databaseFile;
  late GoalDatabase database;
  late SqliteGoalRepository goalRepository;
  late SqliteDailyActionRepository actionRepository;
  late BackupService service;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    databaseFile = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}'
      'trajectory-backup-test-${DateTime.now().microsecondsSinceEpoch}.db',
    );
    database = GoalDatabase(databasePath: databaseFile.path);
    goalRepository = SqliteGoalRepository(database: database);
    actionRepository = SqliteDailyActionRepository(database: database);
    service = BackupService(
      goalRepository: goalRepository,
      actionRepository: actionRepository,
    );
  });

  tearDown(() async {
    await database.close();
    if (databaseFile.existsSync()) {
      await databaseFile.delete();
    }
  });

  Goal goal() {
    return Goal(
      id: 'goal-1',
      title: 'Read',
      type: GoalType.quantitative,
      startDate: DateTime.utc(2026, 1, 1),
      deadline: DateTime.utc(2026, 1, 3),
      targetValue: 3,
      unit: 'pages',
    );
  }

  DailyAction action(String id, DateTime date) {
    return DailyAction(
      id: id,
      goalId: 'goal-1',
      actionDate: date,
      plannedValue: 1,
      unit: 'pages',
    );
  }

  test('export then import round-trips goals and actions', () async {
    await goalRepository.saveGoal(goal());
    await actionRepository.save(
      action('goal-1-2026-01-01', DateTime.utc(2026)),
    );
    await actionRepository.save(
      action('goal-1-2026-01-02', DateTime.utc(2026, 1, 2)),
    );

    final json = await service.exportJson();

    // Wipe the database, then restore from the exported JSON.
    await actionRepository.deleteForGoal('goal-1');
    await goalRepository.deleteGoal('goal-1');
    expect(await goalRepository.getGoals(), isEmpty);

    final result = await service.importJson(json);

    expect(result.goalsImported, 1);
    expect(result.actionsImported, 2);
    final restoredGoals = await goalRepository.getGoals();
    expect(restoredGoals.single.title, 'Read');
    expect(restoredGoals.single.targetValue, 3);
    final restoredActions = await actionRepository.getForGoal('goal-1');
    expect(restoredActions, hasLength(2));
  });

  test('import is idempotent when applied twice', () async {
    await goalRepository.saveGoal(goal());
    await actionRepository.save(
      action('goal-1-2026-01-01', DateTime.utc(2026)),
    );
    final json = await service.exportJson();

    await service.importJson(json);
    final result = await service.importJson(json);

    expect(result.goalsImported, 1);
    expect(await actionRepository.getForGoal('goal-1'), hasLength(1));
  });

  test('rejects invalid JSON and foreign documents', () async {
    expect(() => service.importJson('not json'), throwsFormatException);
    expect(
      () => service.importJson('{"format":"other"}'),
      throwsFormatException,
    );
    expect(
      () => service.importJson(
        '{"format":"trajectory-backup","version":99,"goals":[],"dailyActions":[]}',
      ),
      throwsFormatException,
    );
  });

  test('rejects actions that reference unknown goals', () async {
    final bad = '''
{
  "format": "trajectory-backup",
  "version": 1,
  "goals": [],
  "dailyActions": [
    {
      "id": "a-1",
      "goal_id": "missing",
      "action_date": "2026-01-01T00:00:00.000Z",
      "planned_value": 1.0,
      "completed_value": 0.0,
      "unit": "pages",
      "status": "planned",
      "completed_at": null,
      "created_at": "2026-01-01T00:00:00.000Z",
      "updated_at": "2026-01-01T00:00:00.000Z"
    }
  ]
}
''';
    expect(() => service.importJson(bad), throwsFormatException);
  });

  test('an empty backup imports cleanly', () async {
    final result = await service.importJson(
      '{"format":"trajectory-backup","version":1,'
      '"goals":[],"dailyActions":[]}',
    );
    expect(result.goalsImported, 0);
    expect(result.actionsImported, 0);
  });

  test('a partially corrupt import leaves existing data untouched', () async {
    final existing = Goal(
      id: 'keep-me',
      title: 'Existing goal',
      type: GoalType.quantitative,
      startDate: DateTime.utc(2026, 1, 1),
      deadline: DateTime.utc(2026, 2, 1),
      targetValue: 10,
      unit: 'pages',
    );
    await goalRepository.saveGoal(existing);

    // Valid envelope, but the second goal entry is corrupt (bad type).
    const corrupt = '''
{
  "format": "trajectory-backup",
  "version": 1,
  "goals": [
    {
      "id": "new-goal",
      "title": "Imported",
      "description": null,
      "type": "quantitative",
      "category": null,
      "start_date": "2026-01-01T00:00:00.000Z",
      "deadline": "2026-02-01T00:00:00.000Z",
      "end_date": null,
      "target_value": 5.0,
      "current_value": 0.0,
      "unit": "pages",
      "frequency": null,
      "period": null,
      "duration_minutes": null,
      "status": "active",
      "created_at": "2026-01-01T00:00:00.000Z",
      "updated_at": "2026-01-01T00:00:00.000Z"
    },
    {"id": 42, "title": null}
  ],
  "dailyActions": []
}
''';
    expect(() => service.importJson(corrupt), throwsFormatException);

    // Nothing was written: the valid first goal was NOT imported, and the
    // pre-existing goal is intact.
    final goals = await goalRepository.getGoals();
    expect(goals, hasLength(1));
    expect(goals.single.id, 'keep-me');
    expect(goals.single.title, 'Existing goal');
  });
  test(
    'preferences round trip includes notifications window language theme onboarding',
    () async {
      SharedPreferences.setMockInitialValues({
        'notificationsEnabled': false,
        'reminderHour': 10,
        'reminderMinute': 15,
        'reminderEndMinutes': 1200,
        'reminderIntervalMinutes': 60,
        'locale': 'ar',
        'themeMode': 'dark',
        'onboardingSeen': true,
      });
      final backup = await service.exportJson();
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      await service.importJson(backup);
      expect(prefs.getBool('notificationsEnabled'), false);
      expect(prefs.getInt('reminderHour'), 10);
      expect(prefs.getInt('reminderMinute'), 15);
      expect(prefs.getInt('reminderEndMinutes'), 1200);
      expect(prefs.getInt('reminderIntervalMinutes'), 60);
      expect(prefs.getString('locale'), 'ar');
      expect(prefs.getString('themeMode'), 'dark');
      expect(prefs.getBool('onboardingSeen'), true);
    },
  );
  test(
    'full replace removes unrelated goals and history; merge keeps them',
    () async {
      await goalRepository.saveGoal(goal());
      final backup = await service.exportJson();
      await goalRepository.saveGoal(goal().copyWith(id: 'other'));
      await service.importJson(backup);
      expect((await goalRepository.getGoals()).length, 2);
      await service.importJson(backup, replaceAll: true);
      expect((await goalRepository.getGoals()).single.id, 'goal-1');
    },
  );
  test(
    'legacy backup leaves preferences and full replace clears database settings',
    () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('themeMode', 'dark');
      final db = await database.database;
      await db.insert('app_settings', {'key': 'daily_minutes', 'value': '80'});
      await service.importJson(
        '{"format":"trajectory-backup","version":1,"goals":[],"dailyActions":[]}',
        replaceAll: true,
      );
      expect(prefs.getString('themeMode'), 'dark');
      expect(await db.query('app_settings'), isEmpty);
    },
  );
  test(
    'priority scheduling toggle survives export and import; corrupt value is rejected',
    () async {
      final db = await database.database;
      await db.insert('app_settings', {
        'key': 'priority_scheduling',
        'value': '0',
      });
      final backup = await service.exportJson();
      await db.delete(
        'app_settings',
        where: 'key = ?',
        whereArgs: ['priority_scheduling'],
      );
      await service.importJson(backup);
      final restored = await db.query(
        'app_settings',
        where: 'key = ?',
        whereArgs: ['priority_scheduling'],
      );
      expect(restored.single['value'], '0');

      final raw = jsonDecode(backup) as Map<String, dynamic>;
      raw['planningSettings'] = [
        {'key': 'priority_scheduling', 'value': 'banana'},
      ];
      await expectLater(
        service.importJson(jsonEncode(raw)),
        throwsFormatException,
      );
      expect(
        (await db.query(
              'app_settings',
              where: 'key = ?',
              whereArgs: ['priority_scheduling'],
            ))
            .single['value'],
        '0',
        reason: 'a rejected import leaves the stored setting untouched',
      );
    },
  );
  test(
    'invalid preferences or late corrupt budget cannot erase existing data',
    () async {
      await goalRepository.saveGoal(goal());
      final raw =
          jsonDecode(await service.exportJson()) as Map<String, dynamic>;
      raw['preferences']['reminderHour'] = 30;
      await expectLater(
        service.importJson(jsonEncode(raw), replaceAll: true),
        throwsFormatException,
      );
      expect((await goalRepository.getGoals()).length, 1);
      raw['preferences']['reminderHour'] = 9;
      raw['planningSettings'] = [
        {'key': 'daily_minutes', 'value': 'bad'},
      ];
      await expectLater(
        service.importJson(jsonEncode(raw), replaceAll: true),
        throwsFormatException,
      );
      expect((await goalRepository.getGoals()).length, 1);
      expect(
        await (await database.database).query(
          'app_settings',
          where: 'key = ?',
          whereArgs: [BackupPreferences.pendingKey],
        ),
        isEmpty,
      );
    },
  );
  test(
    'pending preference journal replays after interruption and system locale removes override',
    () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('locale', 'ar');
      final db = await database.database;
      await db.insert('app_settings', {
        'key': BackupPreferences.pendingKey,
        'value': jsonEncode({
          ...BackupPreferences.defaults,
          'themeMode': 'dark',
        }),
      });
      await BackupPreferences.replay(db);
      expect(prefs.getString('themeMode'), 'dark');
      expect(prefs.getString('locale'), isNull);
      expect(await db.query('app_settings'), isEmpty);
    },
  );
}
