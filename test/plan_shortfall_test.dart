// Regression tests for goals that no longer fit their deadline and daily
// limit (found from a real C# Course goal: 37 lessons left, limit 4, 9 days).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_shortfall_card.dart';
import 'package:trajectory/l10n/app_localizations.dart';

GoalPlanningInput input({
  required int days,
  required double target,
  double current = 0,
  double? cap,
  List<int> weekdays = const [],
}) {
  final start = DateTime.utc(2026, 11, 28);
  return GoalPlanningInput(
    goalId: 'c',
    startDate: start,
    endDate: start.add(Duration(days: days - 1)),
    targetAmount: target,
    currentAmount: current,
    availableWeekdays: weekdays,
    dailyCap: cap,
    unit: 'lessons',
  );
}

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  group('PlanShortfallService', () {
    final service = PlanShortfallService();

    test('the reported goal: 37 left, 9 days, limit 4', () {
      final partial = service.plan(
        input(days: 9, target: 47, current: 10, cap: 4),
      )!;
      expect(partial.actions, hasLength(9));
      expect(partial.actions.every((a) => a.plannedValue == 4), isTrue);
      expect(partial.shortfall.unplacedAmount, 1);
      expect(partial.shortfall.suggestedDailyCap, 5);
      expect(partial.shortfall.suggestedDeadline, DateTime.utc(2026, 12, 7));
    });

    test('returns null when the plan fits or has no limit', () {
      expect(service.plan(input(days: 9, target: 36, cap: 4)), isNull);
      expect(service.plan(input(days: 9, target: 37)), isNull);
    });

    test('suggested fixes really make the plan feasible', () {
      final base = input(days: 9, target: 47, current: 10, cap: 4);
      final partial = service.plan(base)!;
      final planner = GoalPlanningService();
      final raised = GoalPlanningInput(
        goalId: 'c',
        startDate: base.startDate,
        endDate: base.endDate,
        targetAmount: 47,
        currentAmount: 10,
        dailyCap: partial.shortfall.suggestedDailyCap,
        unit: 'lessons',
      );
      expect(() => planner.plan(raised), returnsNormally);
      final extended = GoalPlanningInput(
        goalId: 'c',
        startDate: base.startDate,
        endDate: partial.shortfall.suggestedDeadline!,
        targetAmount: 47,
        currentAmount: 10,
        dailyCap: 4,
        unit: 'lessons',
      );
      expect(() => planner.plan(extended), returnsNormally);
      final oneDayEarlier = GoalPlanningInput(
        goalId: 'c',
        startDate: base.startDate,
        endDate: partial.shortfall.suggestedDeadline!.subtract(
          const Duration(days: 1),
        ),
        targetAmount: 47,
        currentAmount: 10,
        dailyCap: 4,
        unit: 'lessons',
      );
      expect(() => planner.plan(oneDayEarlier), throwsStateError);
    });

    test('weekday limits only count eligible days', () {
      final partial = service.plan(
        input(days: 14, target: 30, cap: 4, weekdays: const [1, 3, 5]),
      )!;
      expect(
        partial.actions.every(
          (a) => const [1, 3, 5].contains(a.actionDate.weekday),
        ),
        isTrue,
      );
      expect(partial.shortfall.unplacedAmount, greaterThan(0));
      final extra = partial.shortfall.suggestedDeadline!;
      expect(const [1, 3, 5].contains(extra.weekday), isTrue);
    });
  });

  group('cubit', () {
    late GoalDatabase database;
    late SqliteGoalRepository goalRepository;
    late SqliteDailyActionRepository actionRepository;
    late GoalCubit goalCubit;
    late DailyActionCubit actionCubit;
    late DateTime today;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final file = File(
        '${Directory.systemTemp.path}${Platform.pathSeparator}'
        'traj-shortfall-${DateTime.now().microsecondsSinceEpoch}.db',
      );
      database = GoalDatabase(databasePath: file.path);
      goalRepository = SqliteGoalRepository(database: database);
      actionRepository = SqliteDailyActionRepository(database: database);
      goalCubit = GoalCubit(
        repository: goalRepository,
        actionRepository: actionRepository,
      );
      actionCubit = DailyActionCubit(
        actionRepository: actionRepository,
        goalRepository: goalRepository,
      );
      final now = DateTime.now();
      today = DateTime.utc(now.year, now.month, now.day);
    });

    tearDown(() async {
      await goalCubit.close();
      await actionCubit.close();
      await database.close();
    });

    /// Saves directly (addGoal refuses an infeasible plan), which is how a
    /// goal that fitted yesterday looks after a missed day.
    Future<void> saveTightGoal() async {
      await goalRepository.saveGoal(
        Goal(
          id: 'c',
          title: 'C# Course',
          type: GoalType.quantitative,
          startDate: today.subtract(const Duration(days: 10)),
          deadline: today.add(const Duration(days: 8)),
          targetValue: 47,
          currentValue: 10,
          unit: 'lessons',
          splitUnits: true,
          dailyCap: 4,
        ),
      );
    }

    test('today is filled up to the limit, not emptied', () async {
      await saveTightGoal();
      await actionCubit.loadToday();
      final shown = actionCubit.state.actions
          .where((a) => a.actionDate == today && a.goalId == 'c')
          .toList();
      expect(shown.fold<double>(0, (s, a) => s + a.plannedValue), 4);
      expect(actionCubit.state.shortfalls['c']!.unplacedAmount, 1);
      expect(actionCubit.state.unfixableGoalIds, isEmpty);
      final all = await actionRepository.getForGoal('c');
      expect(
        all.where((a) => a.status == DailyActionStatus.rescheduled),
        isEmpty,
      );
    });

    test('applying either suggestion clears the shortfall', () async {
      await saveTightGoal();
      await actionCubit.loadToday();
      final shortfall = actionCubit.state.shortfalls['c']!;
      var goal = (await goalRepository.getGoals()).single;
      await goalCubit.loadGoals();
      await goalCubit.updateGoal(
        goal.copyWith(deadline: shortfall.suggestedDeadline),
      );
      goal = goalCubit.state.goals.single;
      await actionCubit.recalculateGoal(goal);
      expect(actionCubit.state.shortfalls, isEmpty);
      expect(goalCubit.state.errorMessage, isNull);

      // Back to the tight state (saved directly: edits to an infeasible
      // plan are refused by updateGoal, as before).
      await goalRepository.saveGoal(
        goal.copyWith(
          deadline: today.add(const Duration(days: 8)),
          dailyCap: 4,
        ),
      );
      await goalCubit.loadGoals();
      await actionCubit.recalculateGoal(goalCubit.state.goals.single);
      expect(actionCubit.state.shortfalls, isNotEmpty);
      await goalCubit.updateGoal(
        goalCubit.state.goals.single.copyWith(
          dailyCap: shortfall.suggestedDailyCap,
        ),
      );
      await actionCubit.recalculateGoal(goalCubit.state.goals.single);
      expect(actionCubit.state.shortfalls, isEmpty);
    });
  });

  group('stats', () {
    test('a rescheduled row today or later is not a missed day', () {
      final todayDate = DateTime.utc(2026, 11, 28);
      DailyAction row(DateTime d, DailyActionStatus s) => DailyAction(
        id: 'a-${d.day}-${s.name}',
        goalId: 'c',
        actionDate: d,
        plannedValue: 1,
        unit: 'x',
        status: s,
      );
      final activity = bucketActivity(
        [
          row(todayDate, DailyActionStatus.rescheduled),
          row(
            todayDate.subtract(const Duration(days: 1)),
            DailyActionStatus.missed,
          ),
        ],
        todayDate,
        3,
      );
      expect(activity.map((d) => d.hasMissed), [false, true, false]);
    });
  });

  testWidgets('card shows the goal state and both fixes (AR and EN)', (
    tester,
  ) async {
    final goal = Goal(
      id: 'c',
      title: 'C# Course',
      type: GoalType.quantitative,
      startDate: DateTime.utc(2026, 11, 18),
      deadline: DateTime.utc(2026, 12, 6),
      targetValue: 47,
      unit: 'lessons',
      splitUnits: true,
      dailyCap: 4,
    );
    final shortfall = PlanShortfall(
      goalId: 'c',
      unplacedAmount: 1,
      dailyCap: 4,
      suggestedDeadline: DateTime.utc(2026, 12, 7),
      suggestedDailyCap: 5,
    );
    for (final locale in const [Locale('en'), Locale('ar')]) {
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            body: MultiBlocProvider(
              providers: [
                BlocProvider<GoalCubit>.value(value: GoalCubit()),
                BlocProvider<DailyActionCubit>.value(value: DailyActionCubit()),
              ],
              child: GoalShortfallCard(goal: goal, shortfall: shortfall),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(OutlinedButton), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    }
  });
}
