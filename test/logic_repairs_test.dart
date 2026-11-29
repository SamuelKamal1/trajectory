import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:io';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/core/backup/backup_service.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_state.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_form_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';

void main() {
  late GoalDatabase db;
  late SqliteGoalRepository gr;
  late SqliteDailyActionRepository ar;
  late GoalCubit gc;
  late DailyActionCubit ac;
  late String path;
  final now = DateTime.now();
  final today = DateTime.utc(now.year, now.month, now.day);
  Goal goal(
    String id, {
    int start = 0,
    int end = 1,
    double target = 10,
    double current = 0,
  }) => Goal(
    id: id,
    title: id,
    type: GoalType.quantitative,
    startDate: today.add(Duration(days: start)),
    deadline: today.add(Duration(days: end)),
    targetValue: target,
    currentValue: current,
    unit: 'pages',
    splitUnits: true,
  );
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    path = '/tmp/fixed-${DateTime.now().microsecondsSinceEpoch}.db';
    db = GoalDatabase(databasePath: path);
    gr = SqliteGoalRepository(database: db);
    ar = SqliteDailyActionRepository(database: db);
    gc = GoalCubit(repository: gr, actionRepository: ar);
    ac = DailyActionCubit(goalRepository: gr, actionRepository: ar);
  });
  tearDown(() async {
    await gc.close();
    await ac.close();
    await db.close();
    if (File(path).existsSync()) File(path).deleteSync();
  });
  test('optional weekdays and cap constrain every generated task', () {
    final p = GoalPlanningService().plan(
      GoalPlanningInput(
        goalId: 'c',
        startDate: today,
        endDate: today.add(const Duration(days: 13)),
        targetAmount: 4,
        unit: 'pages',
        availableWeekdays: [1, 3],
        dailyCap: 1,
      ),
    );
    expect(
      p.actions.every(
        (a) => [1, 3].contains(a.actionDate.weekday) && a.plannedValue <= 1,
      ),
      isTrue,
    );
    expect(p.actions.fold<double>(0, (v, a) => v + a.plannedValue), 4);
    expect(
      () => GoalPlanningService().plan(
        GoalPlanningInput(
          goalId: 'c',
          startDate: today,
          endDate: today,
          targetAmount: 5,
          unit: 'pages',
          dailyCap: 1,
        ),
      ),
      throwsStateError,
    );
  });
  test('planning options survive database and backup', () async {
    await gc.addGoal(
      goal('g', end: 13, target: 2).copyWith(
        availableWeekdays: [1, 3],
        dailyCap: 1,
        minutesPerUnit: 2,
        priority: 3,
      ),
    );
    final service = BackupService(goalRepository: gr, actionRepository: ar);
    await service.importJson(await service.exportJson());
    final g = (await gr.getGoals()).single;
    expect(g.availableWeekdays, [1, 3]);
    expect(g.dailyCap, 1);
    expect(g.minutesPerUnit, 2);
    expect(g.priority, 3);
  });
  test(
    'capacity infeasibility stays isolated and no partial goal saves',
    () async {
      await gc.addGoal(goal('bad', target: 20).copyWith(dailyCap: 1));
      expect(gc.state.errorMessage, contains('planInfeasible'));
      expect(await gr.getGoals(), isEmpty);
      await gc.addGoal(goal('g', target: 2).copyWith(dailyCap: 1));
      await ac.loadToday();
      await gc.addGoal(goal('other'));
      final g = (await gr.getGoals()).firstWhere((g) => g.id == 'g');
      await gr.saveGoal(g.copyWith(dailyCap: .1));
      await ac.loadToday();
      expect(ac.state.infeasibleGoalIds, contains('g'));
      expect(ac.state.actions.any((a) => a.goalId == 'other'), isTrue);
      // Changed with the shortfall fix: the goal is flagged with fixes and
      // its days are filled up to the limit instead of being emptied.
      expect(ac.state.shortfalls['g']!.unplacedAmount, greaterThan(0));
      final shown = ac.state.actions.where((a) => a.goalId == 'g');
      expect(shown.every((a) => a.plannedValue <= .1 + 1e-9), isTrue);
    },
  );
  test('weekly occurrences obey selected weekdays', () {
    final p = GoalPlanningService().planRecurring(
      goalId: 'h',
      startDate: today,
      endDate: today.add(const Duration(days: 13)),
      frequency: 3,
      period: GoalPeriod.weekly,
      availableWeekdays: [1, 3],
    );
    expect(p.actions.length, 6);
    expect(
      p.actions.every((a) => [1, 3].contains(a.actionDate.weekday)),
      isTrue,
    );
  });
  test('caps preserved across random feasible allocations', () {
    for (var count = 1; count <= 100; count++) {
      final p = GoalPlanningService().plan(
        GoalPlanningInput(
          goalId: 'x',
          startDate: today,
          endDate: today.add(const Duration(days: 9)),
          targetAmount: count / 10,
          unit: 'u',
          dailyCap: 1,
        ),
      );
      expect(p.actions.every((a) => a.plannedValue <= 1), isTrue);
      expect(
        (p.actions.fold<double>(0, (v, a) => v + a.plannedValue) * 100).round(),
        count * 10,
      );
    }
  });
  test(
    'daily time budget included in backup and invalid settings roll back',
    () async {
      await gc.addGoal(goal('g'));
      final sql = await db.database;
      await sql.insert('app_settings', {'key': 'daily_minutes', 'value': '90'});
      final service = BackupService(goalRepository: gr, actionRepository: ar);
      final raw = await service.exportJson();
      await sql.delete('app_settings');
      await service.importJson(raw);
      expect((await sql.query('app_settings')).single['value'], '90');
      final data = jsonDecode(raw) as Map<String, dynamic>;
      data['planningSettings'] = [
        {'key': 'daily_minutes', 'value': 'invalid'},
      ];
      final before = (await ar.getForGoal('g')).map((a) => a.toMap()).toList();
      await expectLater(
        service.importJson(jsonEncode(data)),
        throwsFormatException,
      );
      expect((await ar.getForGoal('g')).map((a) => a.toMap()).toList(), before);
    },
  );
  test('long recurring history backup preserves all 10000 slots', () async {
    final g = Goal(
      id: 'large',
      title: 'large',
      type: GoalType.recurring,
      startDate: today,
      endDate: today.add(const Duration(days: 99)),
      frequency: 100,
      period: GoalPeriod.daily,
    );
    await gc.addGoal(g);
    expect((await ar.getForGoal('large')).length, 10000);
    final backup = BackupService(goalRepository: gr, actionRepository: ar);
    await backup.importJson(await backup.exportJson());
    expect((await ar.getForGoal('large')).length, 10000);
  });
  test('daily frequency means occurrences each day', () {
    final p = GoalPlanningService().planRecurring(
      goalId: 'r',
      startDate: today,
      endDate: today.add(const Duration(days: 6)),
      frequency: 3,
      period: GoalPeriod.daily,
    );
    expect(p.actions.length, 21);
    expect(p.actions.map((a) => a.id).toSet().length, 21);
  });
  test('weekly eight all persist with unique occurrence IDs', () async {
    final g = Goal(
      id: 'r',
      title: 'habit',
      type: GoalType.recurring,
      startDate: today,
      endDate: today.add(const Duration(days: 6)),
      frequency: 8,
      period: GoalPeriod.weekly,
    );
    await gc.addGoal(g);
    expect((await ar.getForGoal('r')).length, 8);
    expect((await gr.getGoals()).single.targetValue, 8);
    await ac.loadToday();
    expect((await ar.getForGoal('r')).length, 8);
  });
  test('different goal completion cannot alter today quota', () async {
    await gc.addGoal(goal('a'));
    await gc.addGoal(goal('b'));
    await ac.loadToday();
    await ar.complete((await ar.getForGoal('a')).first.id);
    await ac.recalculateGoal(
      (await gr.getGoals()).firstWhere((g) => g.id == 'b'),
    );
    final b = await ar.getForGoal('b');
    expect(
      b
          .where((a) => a.actionDate == today)
          .fold<double>(0, (s, a) => s + a.plannedValue),
      5,
    );
    expect(
      b
          .where((a) => a.actionDate == today.add(const Duration(days: 1)))
          .fold<double>(0, (s, a) => s + a.plannedValue),
      5,
    );
  });
  test('skip survives reload and remaining work moves forward', () async {
    await gc.addGoal(goal('g'));
    await ac.loadToday();
    final id = ac.state.actions.first.id;
    await ac.skipAction(id);
    await ac.loadToday();
    expect((await ar.getById(id))!.status, DailyActionStatus.skipped);
    expect(
      (await ar.getForGoal('g'))
          .where((a) => a.actionDate.isAfter(today))
          .fold<double>(0, (s, a) => s + a.plannedValue),
      6,
    );
  });
  test('overdue history retired and cannot double-credit', () async {
    await gc.addGoal(goal('g', start: -1));
    await ac.loadToday();
    final rows = await ar.getForGoal('g');
    expect(rows.first.status, DailyActionStatus.rescheduled);
    await expectLater(ar.complete(rows.first.id), throwsStateError);
    for (final a in rows.where((a) => a.status == DailyActionStatus.planned)) {
      await ar.complete(a.id);
    }
    expect((await gr.getGoals()).single.currentValue, 10);
  });
  test('manual target completion removes pending future tasks', () async {
    await gc.addGoal(goal('g'));
    await ac.loadToday();
    await gc.updateProgress('g', 10);
    await ac.recalculateGoal(gc.state.goals.single);
    expect(
      (await ar.getForGoal(
        'g',
      )).where((a) => a.status == DailyActionStatus.planned),
      isEmpty,
    );
    expect((await gr.getGoals()).single.currentValue, 10);
  });
  test(
    'title edit preserves hidden precise values and whole displayed fields',
    () async {
      final g = goal('g', target: 10.4, current: 3.34);
      final f = GoalFormCubit(initialGoal: g);
      expect(f.currentValueController.text, '3');
      f.titleController.text = 'new';
      expect(f.createGoal().currentValue, 3.34);
      expect(f.createGoal().targetValue, 10.4);
      await f.close();
    },
  );
  test('a completed goal blocks stale completion', () async {
    await gc.addGoal(goal('g'));
    await ac.loadToday();
    final id = ac.state.actions.first.id;
    await gr.saveGoal(
      (await gr.getGoals()).single.copyWith(status: GoalStatus.completed),
    );
    await ac.loadToday();
    await expectLater(ar.complete(id), throwsStateError);
    expect((await gr.getGoals()).single.currentValue, 0);
    expect(await ar.getById(id), isNotNull);
  });
  test('completed goals never generate new tasks', () async {
    await gr.saveGoal(goal('g').copyWith(status: GoalStatus.completed));
    await ac.loadToday();
    expect(ac.state.actions, isEmpty);
  });
  test('duplicate backup rejected without changing existing tasks', () async {
    await gc.addGoal(goal('g'));
    final service = BackupService(goalRepository: gr, actionRepository: ar);
    final data = jsonDecode(await service.exportJson()) as Map<String, dynamic>;
    final list = data['dailyActions'] as List;
    list.insert(1, Map<String, dynamic>.from(list.first as Map));
    final original = await service.exportJson();
    await expectLater(
      service.importJson(jsonEncode(data)),
      throwsFormatException,
    );
    final result = jsonDecode(await service.exportJson()) as Map;
    final before = jsonDecode(original) as Map;
    expect(result['dailyActions'], before['dailyActions']);
  });
  test('failed goal creation and edit roll back goal and plan', () async {
    await gc.addGoal(goal('g'));
    final old = (await gr.getGoals()).single;
    await (await db.database).execute(
      "CREATE TRIGGER fail_plan BEFORE INSERT ON daily_actions BEGIN SELECT RAISE(ABORT, 'test failure'); END",
    );
    await gc.updateGoal(old.copyWith(title: 'changed', targetValue: 20));
    expect(gc.state.errorMessage, isNotNull);
    expect((await gr.getGoals()).single.title, old.title);
    expect((await gr.getGoals()).single.targetValue, 10);
    await gc.addGoal(goal('new'));
    expect((await gr.getGoals()).length, 1);
  });
  test('database insert failure rolls back replacement fully', () async {
    await gc.addGoal(goal('g'));
    final service = BackupService(goalRepository: gr, actionRepository: ar);
    final data = jsonDecode(await service.exportJson()) as Map<String, dynamic>;
    final original = await ar.getForGoal('g');
    await (await db.database).execute(
      "CREATE TRIGGER fail_import BEFORE INSERT ON daily_actions BEGIN SELECT RAISE(ABORT, 'simulated full storage'); END",
    );
    await expectLater(
      service.importJson(jsonEncode(data)),
      throwsA(isA<Exception>()),
    );
    expect(
      (await ar.getForGoal('g')).map((a) => a.toMap()).toList(),
      original.map((a) => a.toMap()).toList(),
    );
  });
  test('same-day recurring backup round-trip preserves all slots', () async {
    await gc.addGoal(
      Goal(
        id: 'r',
        title: 'r',
        type: GoalType.recurring,
        startDate: today,
        endDate: today,
        frequency: 3,
        period: GoalPeriod.daily,
      ),
    );
    final service = BackupService(goalRepository: gr, actionRepository: ar);
    final data = await service.exportJson();
    await service.importJson(data);
    expect((await ar.getForGoal('r')).length, 3);
  });
  test('a legacy archived finished goal loads as completed, not on-track', () async {
    await gc.addGoal(goal('g', current: 10));
    expect(gc.state.goals.single.status, GoalStatus.completed);
    // Simulate a row written before archiving was retired.
    await (await db.database).update(
      'goals',
      {'status': 'archived'},
      where: 'id = ?',
      whereArgs: ['g'],
    );

    // The retired status loads as active and the load normalization
    // recompletes the finished quantitative goal, so it never lands in
    // the on-track bucket.
    await gc.loadGoals();
    expect(gc.state.goals.single.status, GoalStatus.completed);
    expect((await gr.getGoals()).single.status, GoalStatus.completed);
    expect(gc.state.countWithStatus(GoalScheduleStatus.onTrack), 0);
  });
  test('a legacy paused unfinished goal comes back active and counts again', () async {
    await gc.addGoal(goal('g', current: 5));
    await (await db.database).update(
      'goals',
      {'status': 'paused'},
      where: 'id = ?',
      whereArgs: ['g'],
    );

    await gc.loadGoals();
    expect(gc.state.goals.single.status, GoalStatus.active);
    expect((await gr.getGoals()).single.status, GoalStatus.active);
    expect(gc.state.countWithStatus(GoalScheduleStatus.onTrack), 1);
  });
  test('new completed and raised target lifecycle stay consistent', () async {
    await gc.addGoal(goal('g', current: 10));
    expect(gc.state.goals.single.status, GoalStatus.completed);
    await gc.updateGoal(gc.state.goals.single.copyWith(targetValue: 20));
    expect((await gr.getGoals()).single.status, GoalStatus.active);
  });
  test('future start pace uses active days only', () {
    final s = const GoalStatsService().compute(
      targetAmount: 100,
      currentAmount: 0,
      startDate: today.add(const Duration(days: 9)),
      endDate: today.add(const Duration(days: 18)),
      actions: [],
      today: today,
    );
    expect(s.requiredDailyPace, 10);
  });
  test(
    'manual progress reset followed by undo cannot debit old baseline',
    () async {
      await gc.addGoal(goal('g'));
      await ac.loadToday();
      final id = ac.state.actions.first.id;
      await ac.completeAction(id);
      await gc.loadGoals();
      await gc.updateProgress('g', 0);
      await ac.undoAction(id);
      expect((await gr.getGoals()).single.currentValue, 0);
      expect(
        (await (await db.database).query('progress_adjustments')).length,
        1,
      );
    },
  );
  test(
    'fractional arithmetic stays at two-decimal storage precision',
    () async {
      await gc.addGoal(goal('g', target: .3, end: 2));
      for (final a in await ar.getForGoal('g')) {
        await ar.complete(a.id);
      }
      expect((await gr.getGoals()).single.currentValue, .3);
    },
  );
  test('whole units never generate zero rounded work', () {
    final p = GoalPlanningService().plan(
      GoalPlanningInput(
        goalId: 'g',
        startDate: today,
        endDate: today.add(const Duration(days: 2)),
        targetAmount: 1,
        unit: 'page',
      ),
    );
    expect(p.actions.map((a) => a.plannedValue), [1]);
  });
  test('recorded history blocks unit or duration conversion', () async {
    await gc.addGoal(
      Goal(
        id: 'r',
        title: 'r',
        type: GoalType.recurring,
        startDate: today,
        endDate: today.add(const Duration(days: 3)),
        frequency: 1,
        period: GoalPeriod.daily,
        durationMinutes: 30,
      ),
    );
    await ac.loadToday();
    await ac.completeAction(ac.state.actions.first.id);
    await gc.loadGoals();
    final f = GoalFormCubit(initialGoal: gc.state.goals.single);
    f.durationMinutesController.clear();
    await gc.updateGoal(f.createGoal());
    expect(gc.state.errorMessage, contains('historyUnitLocked'));
    expect((await gr.getGoals()).single.durationMinutes, 30);
    await f.close();
  });
  test(
    'legacy impossible row opens unknown with archived original and clean baseline resolution',
    () async {
      await gc.addGoal(goal('g'));
      await (await db.database).update('goals', {'current_value': 15});
      await db.close();
      db = GoalDatabase(databasePath: path);
      gr = SqliteGoalRepository(database: db);
      ar = SqliteDailyActionRepository(database: db);
      await gc.close();
      gc = GoalCubit(repository: gr, actionRepository: ar);
      await gc.loadGoals();
      expect(gc.state.goals.single.needsReview, isTrue);
      final data =
          jsonDecode(
                await BackupService(
                  goalRepository: gr,
                  actionRepository: ar,
                ).exportJson(),
              )
              as Map;
      expect((data['recoveryArchive'] as List), hasLength(1));
      expect(
        (jsonDecode(data['recoveryArchive'][0]['payload'])
            as Map)['goals'][0]['current_value'],
        15,
      );
      await gc.updateProgress('g', 7);
      expect((await gr.getGoals()).single.needsReview, isFalse);
      expect((await gr.getGoals()).single.currentValue, 7);
    },
  );

  test(
    'version3 migration preserves slots dates credits and detects invalid rows',
    () async {
      await db.close();
      sqfliteFfiInit();
      final old = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 3,
          onCreate: (d, v) async {
            await d.execute(
              'CREATE TABLE goals (id TEXT PRIMARY KEY,title TEXT NOT NULL,description TEXT,type TEXT NOT NULL,category TEXT,start_date TEXT NOT NULL,deadline TEXT,end_date TEXT,target_value REAL,current_value REAL NOT NULL,unit TEXT,frequency INTEGER,period TEXT,duration_minutes INTEGER,status TEXT NOT NULL,created_at TEXT NOT NULL,updated_at TEXT NOT NULL)',
            );
            await d.execute(
              'CREATE TABLE daily_actions (id TEXT PRIMARY KEY, goal_id TEXT NOT NULL,action_date TEXT NOT NULL,planned_value REAL NOT NULL,completed_value REAL NOT NULL DEFAULT 0,unit TEXT NOT NULL,status TEXT NOT NULL,completed_at TEXT,created_at TEXT NOT NULL,updated_at TEXT NOT NULL,FOREIGN KEY(goal_id) REFERENCES goals(id) ON DELETE CASCADE, UNIQUE(goal_id,action_date))',
            );
          },
        ),
      );
      final g = goal('g');
      final gm = g.toMap()
        ..remove('needs_review')
        ..remove('available_weekdays')
        ..remove('daily_cap')
        ..remove('minutes_per_unit')
        ..remove('priority')
        ..remove('split_units');
      await old.insert('goals', gm);
      final a = DailyAction(
        id: 'g-day',
        goalId: 'g',
        actionDate: today,
        plannedValue: 5,
        completedValue: 5,
        status: DailyActionStatus.completed,
        unit: 'pages',
      );
      final am = a.toMap()..remove('progress_credit');
      await old.insert('daily_actions', am);
      await old.close();
      db = GoalDatabase(databasePath: path);
      ar = SqliteDailyActionRepository(database: db);
      gr = SqliteGoalRepository(database: db);
      expect((await ar.getForGoal('g')).single.completedValue, 5);
      expect((await ar.getForGoal('g')).single.progressCredit, isNull);
      await expectLater(ar.undo('g-day'), throwsStateError);
      expect((await gr.getGoals()).single.currentValue, 0);
      final tables = await (await db.database).rawQuery(
        'PRAGMA table_info(daily_actions)',
      );
      expect(tables.any((r) => r['name'] == 'progress_credit'), isTrue);
    },
  );
  test('recurring adherence reflects missed past scheduled slots', () async {
    await gc.addGoal(
      Goal(
        id: 'r',
        title: 'r',
        type: GoalType.recurring,
        startDate: today.subtract(const Duration(days: 2)),
        endDate: today,
        frequency: 1,
        period: GoalPeriod.daily,
      ),
    );
    expect((await gr.getGoals()).single.progress, 0);
    final past = (await ar.getForGoal('r')).first;
    await ar.complete(past.id);
    expect((await gr.getGoals()).single.progress, .5);
  });
  test('credit survives backup and undo remains exact', () async {
    await gc.addGoal(goal('g'));
    final id = (await ar.getForGoal('g')).first.id;
    await ar.complete(id);
    final service = BackupService(goalRepository: gr, actionRepository: ar);
    final data = await service.exportJson();
    await service.importJson(data);
    await ar.undo(id);
    expect((await gr.getGoals()).single.currentValue, 0);
  });
  test('manual adjustment archive survives backup restore', () async {
    await gc.addGoal(goal('g'));
    await gc.updateProgress('g', 3);
    final service = BackupService(goalRepository: gr, actionRepository: ar);
    final data = await service.exportJson();
    await service.importJson(data);
    expect(
      (await (await db.database).query('progress_adjustments')),
      hasLength(1),
    );
  });
}
