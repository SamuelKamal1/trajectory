import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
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

  setUp(() {
    databaseFile = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}'
      'trajectory-test-${DateTime.now().microsecondsSinceEpoch}.db',
    );
    database = GoalDatabase(databasePath: databaseFile.path);
    goalRepository = SqliteGoalRepository(database: database);
    actionRepository = SqliteDailyActionRepository(database: database);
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

  List<DailyAction> actions() {
    return [
      DailyAction(
        id: 'goal-1-2026-01-01',
        goalId: 'goal-1',
        actionDate: DateTime.utc(2026, 1, 1),
        plannedValue: 1,
        unit: 'pages',
      ),
      DailyAction(
        id: 'goal-1-2026-01-02',
        goalId: 'goal-1',
        actionDate: DateTime.utc(2026, 1, 2),
        plannedValue: 1,
        unit: 'pages',
      ),
    ];
  }

  test('persists actions and queries inclusive date ranges', () async {
    await goalRepository.saveGoal(goal());
    await actionRepository.generateMissing(actions());

    expect(
      await actionRepository.getForDate(DateTime(2026, 1, 1)),
      hasLength(1),
    );
    expect(
      await actionRepository.getForDateRange(
        DateTime(2026, 1, 1),
        DateTime(2026, 1, 2),
      ),
      hasLength(2),
    );
    expect((await actionRepository.getById(actions().first.id))!.unit, 'pages');
  });

  test('generation is idempotent and preserves existing actions', () async {
    await goalRepository.saveGoal(goal());
    final initial = actions();
    expect(await actionRepository.generateMissing(initial), 2);

    final changed = DailyAction(
      id: initial.first.id,
      goalId: initial.first.goalId,
      actionDate: initial.first.actionDate,
      plannedValue: 99,
      unit: initial.first.unit,
    );
    expect(await actionRepository.generateMissing([changed]), 0);
    expect((await actionRepository.getById(initial.first.id))!.plannedValue, 1);
  });

  test('completion and undo atomically update parent goal progress', () async {
    await goalRepository.saveGoal(goal());
    await actionRepository.save(actions().first);

    await actionRepository.complete(
      actions().first.id,
      completedAt: DateTime.utc(2026, 1, 1, 8),
    );
    expect(
      (await actionRepository.getById(actions().first.id))!.status,
      DailyActionStatus.completed,
    );
    expect((await goalRepository.getGoals()).single.currentValue, 1);

    await actionRepository.undo(actions().first.id);
    expect(
      (await actionRepository.getById(actions().first.id))!.status,
      DailyActionStatus.planned,
    );
    expect((await goalRepository.getGoals()).single.currentValue, 0);

    await actionRepository.complete(actions().first.id);
    await actionRepository.skip(actions().first.id);
    expect(
      (await actionRepository.getById(actions().first.id))!.status,
      DailyActionStatus.skipped,
    );
    expect((await goalRepository.getGoals()).single.currentValue, 0);
  });

  test('foreign keys delete actions with their parent goal', () async {
    await goalRepository.saveGoal(goal());
    await actionRepository.save(actions().first);

    await goalRepository.deleteGoal(goal().id);

    expect(await actionRepository.getById(actions().first.id), isNull);
  });

  test('replaces future actions while preserving completed history', () async {
    await goalRepository.saveGoal(goal());
    final initial = actions();
    await actionRepository.generateMissing(initial);
    await actionRepository.complete(initial.first.id);

    await actionRepository.replaceFuture(goal().id, DateTime.utc(2026, 1, 1), [
      DailyAction(
        id: initial.first.id,
        goalId: goal().id,
        actionDate: DateTime.utc(2026, 1, 1),
        plannedValue: 9,
        unit: 'pages',
      ),
      DailyAction(
        id: 'goal-1-2026-01-03',
        goalId: goal().id,
        actionDate: DateTime.utc(2026, 1, 3),
        plannedValue: 2,
        unit: 'pages',
      ),
    ]);

    final stored = await actionRepository.getForDateRange(
      DateTime.utc(2026, 1, 1),
      DateTime.utc(2026, 1, 3),
    );
    // The completed row keeps its id and value; the regenerated row for the
    // same date is kept under a suffixed id instead of being dropped.
    expect(stored, hasLength(3));
    expect(stored.first.status, DailyActionStatus.completed);
    expect(stored.first.plannedValue, 1);
    final regenerated = stored.firstWhere(
      (a) => a.id == '${initial.first.id}/r1',
    );
    expect(regenerated.status, DailyActionStatus.planned);
    expect(regenerated.plannedValue, 9);
    expect(stored.last.plannedValue, 2);
  });

  test('marks planned actions before a date as missed', () async {
    await goalRepository.saveGoal(goal());
    await actionRepository.generateMissing(actions());

    expect(
      await actionRepository.markMissedBefore(DateTime.utc(2026, 1, 2)),
      1,
    );
    expect(
      (await actionRepository.getById(actions().first.id))!.status,
      DailyActionStatus.missed,
    );
  });

  test('allows a missed action to be completed and count progress', () async {
    await goalRepository.saveGoal(goal());
    await actionRepository.save(actions().first);
    await actionRepository.markMissedBefore(DateTime.utc(2026, 1, 2));

    await actionRepository.complete(actions().first.id);

    expect(
      (await actionRepository.getById(actions().first.id))!.status,
      DailyActionStatus.completed,
    );
    expect((await goalRepository.getGoals()).single.currentValue, 1);
  });

  test('saving an edited goal preserves its daily actions', () async {
    await goalRepository.saveGoal(goal());
    await actionRepository.save(actions().first);

    await goalRepository.saveGoal(goal().copyWith(title: 'Read more'));

    expect(await actionRepository.getById(actions().first.id), isNotNull);
    expect((await goalRepository.getGoals()).single.title, 'Read more');
  });

  test('migrates a version 1 database to the daily actions schema', () async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final legacy = await databaseFactory.openDatabase(
      databaseFile.path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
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
    await legacy.close();

    final migrated = await database.database;
    expect(await migrated.getVersion(), GoalDatabase.version);
    final tables = await migrated.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
      ['daily_actions'],
    );
    expect(tables, hasLength(1));
  });

  test('completing the final action completes the parent goal', () async {
    await goalRepository.saveGoal(goal());
    await actionRepository.generateMissing(actions());

    await actionRepository.complete(actions().first.id);
    expect((await goalRepository.getGoals()).single.status, GoalStatus.active);

    // The goal targets 3 pages over 3 planned pages; completing the last
    // two actions reaches the target.
    await goalRepository.saveGoal(goal().copyWith(currentValue: 1));
    await actionRepository.complete(actions().last.id);
    final storedGoal = (await goalRepository.getGoals()).single;
    expect(storedGoal.currentValue, 2);
    expect(storedGoal.status, GoalStatus.active);

    await actionRepository.save(
      DailyAction(
        id: 'goal-1-2026-01-03',
        goalId: 'goal-1',
        actionDate: DateTime.utc(2026, 1, 3),
        plannedValue: 1,
        unit: 'pages',
      ),
    );
    await actionRepository.complete('goal-1-2026-01-03');
    final completedGoal = (await goalRepository.getGoals()).single;
    expect(completedGoal.currentValue, 3);
    expect(completedGoal.status, GoalStatus.completed);
  });

  test('undoing an action below target reopens a completed goal', () async {
    await goalRepository.saveGoal(
      goal().copyWith(currentValue: 2, status: GoalStatus.active),
    );
    await actionRepository.save(actions().first);
    await actionRepository.complete(actions().first.id);
    expect(
      (await goalRepository.getGoals()).single.status,
      GoalStatus.completed,
    );

    await actionRepository.undo(actions().first.id);
    final storedGoal = (await goalRepository.getGoals()).single;
    expect(storedGoal.currentValue, 2);
    expect(storedGoal.status, GoalStatus.active);
  });

  test('completing one action does not complete a recurring goal mid-plan', () async {
    final recurring = Goal(
      id: 'habit-1',
      title: 'Meditate',
      type: GoalType.recurring,
      startDate: DateTime.utc(2026, 1, 1),
      endDate: DateTime.utc(2026, 1, 30),
      frequency: 1,
      period: GoalPeriod.daily,
      targetValue: 2,
      unit: 'sessions',
    );
    await goalRepository.saveGoal(recurring);
    await actionRepository.save(
      DailyAction(
        id: 'habit-1-2026-01-01',
        goalId: 'habit-1',
        actionDate: DateTime.utc(2026, 1, 1),
        plannedValue: 1,
        unit: 'sessions',
      ),
    );
    await actionRepository.save(
      DailyAction(
        id: 'habit-1-2026-01-02',
        goalId: 'habit-1',
        actionDate: DateTime.utc(2026, 1, 2),
        plannedValue: 1,
        unit: 'sessions',
      ),
    );

    await actionRepository.complete('habit-1-2026-01-01');
    final storedGoal = (await goalRepository.getGoals()).single;
    expect(storedGoal.currentValue, 1);
    expect(storedGoal.status, GoalStatus.active);
  });

  test(
    'opening the database does not replace the global database factory',
    () async {
      final factoryBefore = databaseFactoryOrNull;
      await database.database;
      expect(databaseFactoryOrNull, same(factoryBefore));
    },
  );

  test('reopening the database keeps generation idempotent', () async {
    await goalRepository.saveGoal(goal());
    final planned = actions();
    expect(await actionRepository.generateMissing(planned), 2);
    await database.close();

    database = GoalDatabase(databasePath: databaseFile.path);
    actionRepository = SqliteDailyActionRepository(database: database);
    expect(await actionRepository.generateMissing(planned), 0);
    expect(
      await actionRepository.getForDateRange(
        DateTime.utc(2026, 1, 1),
        DateTime.utc(2026, 1, 3),
      ),
      hasLength(2),
    );
  });
}
