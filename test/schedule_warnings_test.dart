import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_state.dart';
import 'package:trajectory/features/DailyActions/presentation/views/widgets/behind_schedule_notice.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';

void main() {
  final n = DateTime.now();
  final today = DateTime.utc(n.year, n.month, n.day);
  Goal goal({
    int start = -1,
    int end = 1,
    double current = 1,
    double? cap,
    List<int> weekdays = const [],
  }) => Goal(
    id: 'g',
    title: 'test',
    type: GoalType.quantitative,
    startDate: today.add(Duration(days: start)),
    deadline: today.add(Duration(days: end)),
    targetValue: 10,
    currentValue: current,
    unit: 'videos',
    dailyCap: cap,
    availableWeekdays: weekdays,
  );

  Future<void> check(
    Goal g, {
    required bool warning,
    bool card = false,
    bool expired = false,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final path =
        '${Directory.systemTemp.path}/schedule-${DateTime.now().microsecondsSinceEpoch}.db';
    final db = GoalDatabase(databasePath: path);
    final gr = SqliteGoalRepository(database: db);
    final ar = SqliteDailyActionRepository(database: db);
    final cubit = DailyActionCubit(goalRepository: gr, actionRepository: ar);
    try {
      await gr.saveGoal(g);
      await cubit.loadToday();
      expect(cubit.state.status, DailyActionStatusState.loaded);
      expect(cubit.state.shortfalls.containsKey(g.id), card);
      final warnings = scheduleWarnings([g], n, cubit.state);
      expect(warnings.isNotEmpty, warning);
      if (warning) expect(warnings.single.expired, expired);
    } finally {
      await cubit.close();
      await db.close();
      File(path).deleteSync();
    }
  }

  test(
    'missed yesterday, due tomorrow: replanned work needs no warning',
    () async {
      await check(goal(), warning: false);
    },
  );
  test('cap cannot fit: existing card only, no duplicate banner', () async {
    await check(goal(cap: 2), warning: false, card: true);
  });
  test('expired unfinished goal retains warning', () async {
    await check(goal(start: -5, end: -1), warning: true, expired: true);
  });
  test('due today with all remaining work planned: no warning', () async {
    await check(goal(start: -3, end: 0), warning: false);
  });
  test('weekday-limited with available tomorrow: no warning', () async {
    await check(
      goal(start: -2, end: 3, weekdays: [(today.weekday % 7) + 1]),
      warning: false,
    );
  });
  test('weekday-limited with no eligible day: card even without cap', () async {
    await check(
      goal(start: 0, end: 0, weekdays: [(today.weekday % 7) + 1]),
      warning: false,
      card: true,
    );
  });
  test('expired goal warns even when its original dates had no eligible day', () {
    final g = goal(start: -1, end: -1,
        weekdays: [(today.weekday % 7) + 1]);
    expect(scheduleWarnings([g], n, const DailyActionState()).single.expired, true);
  });
  test('completed amount does not warn even if status is still active', () {
    expect(
      scheduleWarnings(
        [goal(start: -5, end: -1, current: 10)],
        n,
        const DailyActionState(),
      ),
      isEmpty,
    );
  });
  test('uncovered budget gap warns, but loading does not guess coverage', () {
    final g = goal();
    const conflict = ScheduleConflict(
      goalId: 'g',
      goalTitle: 'test',
      unplacedUnits: 2,
      missingMinutes: 60,
      competingGoalTitles: ['Study'],
    );
    const plan = DailyActionState(
      status: DailyActionStatusState.loaded,
      scheduleConflicts: [conflict],
    );
    expect(scheduleWarnings([g], n, plan).single.expired, false);
    expect(scheduleWarnings([g], n, plan, expiredOnly: true), isEmpty);
    expect(
      scheduleWarnings(
        [g],
        n,
        plan.copyWith(status: DailyActionStatusState.loading),
      ),
      isEmpty,
    );
    expect(
      scheduleWarnings(
        [g],
        n,
        plan.copyWith(
          shortfalls: const {
            'g': PlanShortfall(goalId: 'g', unplacedAmount: 2),
          },
        ),
      ),
      isEmpty,
    );
  });
}
