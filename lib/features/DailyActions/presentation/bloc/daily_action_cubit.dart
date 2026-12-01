import 'package:trajectory/features/Goals/domain/services/skip_planning_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';
import 'package:trajectory/features/Goals/domain/services/workload_service.dart';

import 'daily_action_state.dart';

class DailyActionCubit extends Cubit<DailyActionState> {
  DailyActionCubit({
    DailyActionRepository? actionRepository,
    GoalRepository? goalRepository,
    GoalPlanningService? planningService,
  }) : _actionRepository = actionRepository ?? SqliteDailyActionRepository(),
       _goalRepository = goalRepository ?? SqliteGoalRepository(),
       _planningService = planningService ?? GoalPlanningService(),
       super(const DailyActionState());

  final DailyActionRepository _actionRepository;
  final GoalRepository _goalRepository;
  final GoalPlanningService _planningService;
  final PlanShortfallService _shortfallService = PlanShortfallService();
  static const RecurringHorizon _horizon = RecurringHorizon();

  Future<void> loadToday() async {
    await _run(() async {
      _overdueDays = overdueWindowDays;
      await _refreshToday();
    });
  }

  Future<void> loadDateRange(DateTime startDate, DateTime endDate) async {
    final start = _calendarDate(startDate);
    final end = _calendarDate(endDate);
    if (end.isBefore(start)) {
      throw ArgumentError('End date cannot be before the start date');
    }

    await _run(() async {
      await generateMissingActions();
      final actions = await _actionRepository.getForDateRange(start, end);
      emit(
        state.copyWith(
          status: DailyActionStatusState.loaded,
          actions: actions,
          startDate: start,
          endDate: end,
          clearError: true,
        ),
      );
    });
  }

  Future<void> generateMissingActions({List<Goal>? goals}) async {
    final loadedGoals = goals ?? await _goalRepository.getGoals();
    final actions = <DailyAction>[];
    for (final goal in loadedGoals) {
      if (goal.needsReview || goal.status != GoalStatus.active) continue;
      final endDate = goal.deadline ?? goal.endDate;
      final target = goal.targetValue;
      final unit = goal.unit;
      if (goal.type == GoalType.recurring &&
          goal.frequency != null &&
          goal.period != null) {
        await _refreshRecurring(goal);
        continue;
      }
      if (goal.type != GoalType.quantitative ||
          endDate == null ||
          target == null ||
          unit == null ||
          goal.currentValue >= target) {
        continue;
      }

      if (goal.availableWeekdays.isNotEmpty || goal.dailyCap != null) {
        await _recalculateGoal(
          goal,
          fromDate: await _postponedStartDate(goal, endDate),
        );
        continue;
      }
      final plan = _planningService.plan(
        GoalPlanningInput(
          goalId: goal.id,
          startDate: goal.startDate,
          endDate: endDate,
          targetAmount: target,
          currentAmount: goal.currentValue,
          availableWeekdays: goal.availableWeekdays,
          dailyCap: goal.dailyCap,
          unit: unit,
        ),
      );
      actions.addAll(plan.actions);
    }
    await _actionRepository.generateMissing(actions);
  }

  Future<void> completeAction(String id, {DateTime? completedAt}) async {
    await _run(() async {
      await _actionRepository.complete(id, completedAt: completedAt);
      await _replanAfterAction(id);
      await _reloadCurrentRange();
    });
  }

  Future<void> undoAction(String id) async {
    await _run(() async {
      await _actionRepository.undo(id);
      await _replanAfterAction(id);
      await _reloadCurrentRange();
    });
  }

  Future<SkipPlan?> previewSkip(String id, {bool undo = false}) async {
    final repo = _actionRepository;
    return repo is SqliteDailyActionRepository
        ? repo.previewSkip(id, undo: undo)
        : null;
  }

  Future<void> skipAction(String id, {String? approvedEnd}) async {
    await _run(() async {
      final repo = _actionRepository;
      if (repo is SqliteDailyActionRepository) {
        await repo.setSkippedWithPlan(
          id,
          undo: false,
          approvedEnd: approvedEnd,
        );
      } else {
        await repo.skip(id);
        await _replanAfterAction(id);
      }
      await _reloadCurrentRange();
    });
  }

  Future<void> undoSkip(String id, {String? approvedEnd}) async {
    await _run(() async {
      final repo = _actionRepository;
      if (repo is! SqliteDailyActionRepository) throw StateError('planChanged');
      await repo.setSkippedWithPlan(id, undo: true, approvedEnd: approvedEnd);
      emit(
        state.copyWith(
          infeasibleGoalIds: {...state.infeasibleGoalIds}
            ..remove((await repo.getById(id))?.goalId),
        ),
      );
      await _reloadCurrentRange();
    });
  }

  Future<void> _replanAfterAction(String id) async {
    final action = await _actionRepository.getById(id);
    if (action == null) return;
    final goals = await _goalRepository.getGoals();
    for (final goal in goals.where((g) => g.id == action.goalId)) {
      if (goal.type == GoalType.quantitative) await _recalculateGoal(goal);
    }
  }

  /// Statistics for the goal details screen: pace, forecast, and day counts.
  /// Returns null for goals without a target and end date.
  Future<GoalStats?> loadGoalStats(Goal goal) async {
    if (goal.needsReview) return null;
    // Habit details show adherence, never these pace statistics, so a habit
    // must not pay for reading its history here.
    if (goal.type == GoalType.recurring) return null;
    final endDate = goal.deadline ?? goal.endDate;
    final target = goal.targetValue;
    if (endDate == null || target == null || target <= 0) {
      return null;
    }
    final actions = await _actionRepository.getForGoal(goal.id);
    return const GoalStatsService().compute(
      targetAmount: target,
      currentAmount: goal.currentValue,
      startDate: goal.startDate,
      endDate: endDate,
      actions: actions,
      today: DateTime.now(),
      availableWeekdays: goal.availableWeekdays,
    );
  }

  /// Recent per-day activity for the goal details activity chart.
  Future<List<DayActivity>> loadRecentActivity(
    Goal goal, {
    int days = 14,
  }) async {
    // Only the days the chart shows are read, never the goal's whole
    // history, so the cost stays flat however long the habit runs.
    final now = _calendarDate(DateTime.now());
    final start = now.subtract(Duration(days: days - 1));
    final actions = (await _actionRepository.getForDateRange(start, now))
        .where((action) => action.goalId == goal.id)
        .toList();
    return bucketActivity(actions, DateTime.now(), days);
  }

  void removeGoal(String goalId) {
    final remaining = state.actions
        .where((action) => action.goalId != goalId)
        .toList(growable: false);
    emit(state.copyWith(
      actions: remaining,
      infeasibleGoalIds: {...state.infeasibleGoalIds}..remove(goalId),
      shortfalls: {...state.shortfalls}..remove(goalId),
      scheduleConflicts: state.scheduleConflicts
          .where((conflict) => conflict.goalId != goalId)
          .toList(growable: false),
    ));
  }

  /// Re-runs the priority budget pass and reloads the visible range after
  /// the daily budget (or another scheduling setting) changes, so Today
  /// reflects the new value immediately instead of after a manual refresh.
  Future<void> applySchedulingSettings() async {
    await _run(_reloadCurrentRange);
  }

  Future<void> recalculateFutureActions() async {
    await _run(() async {
      final goals = await _goalRepository.getGoals();
      for (final goal in goals) {
        await _recalculateGoal(goal);
      }
      await _reloadCurrentRange();
    });
  }

  Future<void> recalculateGoal(Goal goal, {DateTime? fromDate}) async {
    await _run(() async {
      await _recalculateGoal(goal, fromDate: fromDate);
      await _refreshToday();
    });
  }

  /// Moves today's planned work for the lowest-priority quantitative goals
  /// so it starts tomorrow instead, repeating until today's known workload
  /// fits the daily time budget. Recurring habits keep their cadence and are
  /// never moved; completed and skipped actions are never touched. Returns
  /// the titles of the moved goals, lowest priority first.
  Future<List<String>> postponeLowPriorityForToday() async {
    final moved = <String>[];
    await _run(() async {
      final repository = _actionRepository;
      if (repository is! SqliteDailyActionRepository) return;
      final db = await repository.database;
      final rows = await db.query(
        'app_settings',
        where: 'key = ?',
        whereArgs: ['daily_minutes'],
      );
      final budget = rows.isEmpty
          ? null
          : double.tryParse(rows.single['value'] as String);
      if (budget == null) return;
      final today = _calendarDate(DateTime.now());
      final tomorrow = today.add(const Duration(days: 1));
      final goals = await _goalRepository.getGoals();
      for (var guard = 0; guard <= goals.length; guard++) {
        final actions = await repository.getForDate(today);
        if (!workloadForDay(goals, actions, today).exceeds(budget)) break;
        final plannedGoalIds = actions
            .where(
              (a) =>
                  a.status == DailyActionStatus.planned ||
                  a.status == DailyActionStatus.missed,
            )
            .map((a) => a.goalId)
            .toSet();
        final movable =
            goals
                .where(
                  (g) =>
                      plannedGoalIds.contains(g.id) &&
                      g.type == GoalType.quantitative &&
                      g.status == GoalStatus.active &&
                      !g.needsReview &&
                      (g.deadline ?? g.endDate)?.isAfter(today) == true,
                )
                .toList()
              // The largest priority number is the lowest priority.
              ..sort((a, b) => b.priority.compareTo(a.priority));
        if (movable.isEmpty) break;
        final goal = movable.first;
        // Mark, never delete: a deleted row is "missing", and
        // generateMissingActions would resurrect it on the next load
        // (undoing the move and duplicating the units). A rescheduled row
        // blocks re-insert by id, is excluded from the workload, and is
        // kept as history like the infeasible flow's rows.
        await db.update(
          'daily_actions',
          {'status': 'rescheduled'},
          where:
              "goal_id = ? AND action_date = ? AND status IN ('planned','missed')",
          whereArgs: [goal.id, today.toIso8601String()],
        );
        try {
          _setShortfall(
            goal.id,
            await _calculateGoal(goal, fromDate: tomorrow),
          );
        } on StateError catch (error) {
          if (!error.toString().contains('planInfeasible')) rethrow;
          await db.update(
            'daily_actions',
            {'status': 'rescheduled'},
            where:
                "goal_id=? AND action_date>=? AND status IN ('planned','missed')",
            whereArgs: [goal.id, today.toIso8601String()],
          );
          emit(
            state.copyWith(
              infeasibleGoalIds: {...state.infeasibleGoalIds, goal.id},
            ),
          );
        }
        moved.add(goal.title);
      }
      await _reloadCurrentRange();
    });
    return moved;
  }

  /// Days of overdue actions loaded initially; each "show older" request
  /// extends the window by this many days so all history stays reachable.
  static const int overdueWindowDays = 14;

  /// How much runway an ongoing habit's window must have left before a
  /// refresh rewrites it. Shorter than the window itself, so most refreshes
  /// are a single lookup.
  static const int _windowRefreshDays = 30;

  int _overdueDays = overdueWindowDays;

  Future<void> _refreshToday() async {
    final today = _calendarDate(DateTime.now());
    final goals = await _goalRepository.getGoals();
    var firstDate = today;
    for (final goal in goals) {
      final start = _calendarDate(goal.startDate);
      if (start.isBefore(firstDate)) {
        firstDate = start;
      }
    }
    // The initial window stays small so long-running goals cannot flood
    // the screen; older overdue actions remain reachable via
    // [loadOlderOverdue].
    final earliestOverdue = today.subtract(Duration(days: _overdueDays - 1));
    if (firstDate.isBefore(earliestOverdue)) {
      firstDate = earliestOverdue;
    }
    await generateMissingActions(goals: goals);
    await recoverMissedActions(goals: goals);
    await _applyPriorityBudget();
    final activeIds = goals
        .where(
          (g) =>
              (g.status == GoalStatus.active ||
                  g.status == GoalStatus.completed) &&
              !g.needsReview,
        )
        .map((g) => g.id)
        .toSet();
    final actions = (await _actionRepository.getForDateRange(
      firstDate,
      today,
    )).where((a) => activeIds.contains(a.goalId)).toList();
    // Skips stay reversible after leaving today's overdue window. Only the
    // skipped rows are read: the goal's completed history is not needed here
    // and grows with its age.
    final repository = _actionRepository;
    for (final goal in goals.where((g) => activeIds.contains(g.id))) {
      final skipped = repository is SqliteDailyActionRepository
          ? await repository.getSkippedForGoal(goal.id)
          : (await repository.getForGoal(goal.id))
                .where((a) => a.status == DailyActionStatus.skipped)
                .toList();
      for (final a in skipped) {
        if (!actions.any((x) => x.id == a.id)) actions.add(a);
      }
    }
    final olderCount = await _actionRepository.countBefore(firstDate);
    emit(
      state.copyWith(
        status: DailyActionStatusState.loaded,
        actions: actions,
        startDate: firstDate,
        endDate: today,
        hasOlderOverdue: olderCount > 0,
        clearError: true,
      ),
    );
  }

  /// Extends the overdue window so older missed actions become visible.
  Future<void> loadOlderOverdue() async {
    await _run(() async {
      _overdueDays += overdueWindowDays;
      await _refreshToday();
    });
  }

  Future<void> recoverMissedActions({List<Goal>? goals}) async {
    final today = _calendarDate(DateTime.now());
    await _actionRepository.markMissedBefore(today);
    final loadedGoals = goals ?? await _goalRepository.getGoals();
    for (final goal in loadedGoals) {
      if (!goal.needsReview &&
          goal.status == GoalStatus.active &&
          goal.type == GoalType.quantitative &&
          goal.targetValue != null &&
          goal.unit != null &&
          (goal.deadline ?? goal.endDate) != null &&
          goal.currentValue < goal.targetValue!) {
        await _recalculateGoal(
          goal,
          fromDate: await _postponedStartDate(
            goal,
            (goal.deadline ?? goal.endDate)!,
          ),
        );
      }
    }
  }

  /// The day a recalc for [goal] should plan from. Normally today; but
  /// when postponeLowPriorityForToday cleared the goal's today rows into
  /// 'rescheduled' (none pending) and the goal still has pending rows in
  /// the future, replanning from today would silently undo the user's
  /// move, so the recalc starts tomorrow instead. An infeasible goal also
  /// has rescheduled today rows but no pending future rows, so it keeps
  /// the normal recalc from today.
  Future<DateTime> _postponedStartDate(Goal goal, DateTime endDate) async {
    final today = _calendarDate(DateTime.now());
    final todayRows = (await _actionRepository.getForDate(today))
        .where((a) => a.goalId == goal.id)
        .toList();
    final clearedOffToday =
        todayRows.any((a) => a.status == DailyActionStatus.rescheduled) &&
        !todayRows.any(
          (a) =>
              a.status == DailyActionStatus.planned ||
              a.status == DailyActionStatus.missed,
        );
    if (!clearedOffToday) return today;
    final futureRows = await _actionRepository.getForDateRange(
      today.add(const Duration(days: 1)),
      endDate,
    );
    final hasFuturePending = futureRows.any(
      (a) =>
          a.goalId == goal.id &&
          (a.status == DailyActionStatus.planned ||
              a.status == DailyActionStatus.missed),
    );
    return hasFuturePending ? today.add(const Duration(days: 1)) : today;
  }

  /// Rebuilds a habit's plan only when it needs rebuilding. A habit with an
  /// end date is replanned as before; an ongoing habit only when its rolling
  /// window is running short, so a refresh does not rewrite about ninety days
  /// of rows on every app open or completed session.
  Future<void> _refreshRecurring(Goal goal) async {
    if (RecurringHorizon.isOngoing(goal)) {
      final repository = _actionRepository;
      if (repository is SqliteDailyActionRepository) {
        final last = await repository.lastPlannedDate(goal.id);
        final today = _calendarDate(DateTime.now());
        final runway = today.add(const Duration(days: _windowRefreshDays));
        if (last != null && !last.isBefore(runway)) return;
      }
    }
    await _recalculateGoal(goal);
  }

  Future<void> _recalculateGoal(Goal goal, {DateTime? fromDate}) async {
    try {
      final shortfall = await _calculateGoal(goal, fromDate: fromDate);
      _setShortfall(goal.id, shortfall);
    } on StateError catch (error) {
      if (!error.toString().contains('planInfeasible')) rethrow;
      // Only habits with an impossible weekday/period combination reach
      // this fallback; quantitative goals get a partial plan instead.
      final repository = _actionRepository;
      if (repository is SqliteDailyActionRepository) {
        await (await repository.database).update(
          'daily_actions',
          {'status': 'rescheduled'},
          where:
              "goal_id=? AND action_date>=? AND status IN ('planned','missed')",
          whereArgs: [goal.id, _calendarDate(DateTime.now()).toIso8601String()],
        );
      }
      emit(
        state.copyWith(
          infeasibleGoalIds: {...state.infeasibleGoalIds, goal.id},
        ),
      );
    }
  }

  /// Records or clears the "does not fit" state for one goal.
  void _setShortfall(String goalId, PlanShortfall? shortfall) {
    final ids = {...state.infeasibleGoalIds}..remove(goalId);
    final shortfalls = {...state.shortfalls}..remove(goalId);
    if (shortfall != null) {
      ids.add(goalId);
      shortfalls[goalId] = shortfall;
    }
    emit(state.copyWith(infeasibleGoalIds: ids, shortfalls: shortfalls));
  }

  /// Replans [goal] from [fromDate]. Returns the shortfall when the work does
  /// not fit the deadline and daily limit; the plan is then filled up to the
  /// limit and the rest is reported, never silently dropped.
  Future<PlanShortfall?> _calculateGoal(Goal goal, {DateTime? fromDate}) async {
    if (goal.needsReview || goal.status != GoalStatus.active) {
      await _actionRepository.replaceFuture(
        goal.id,
        _calendarDate(DateTime.now()),
        const [],
      );
      return null;
    }
    if (goal.type == GoalType.recurring &&
        goal.frequency != null &&
        goal.period != null) {
      final now = DateTime.now();
      final today = _calendarDate(now);
      var startDate = _calendarDate(fromDate ?? today);
      final goalStart = _calendarDate(goal.startDate);
      if (goalStart.isAfter(startDate)) {
        startDate = goalStart;
      }
      // Once today has a completed or skipped session it is closed: it
      // stays as it is and only tomorrow onwards is replanned. Replanning
      // from today put a second session next to the finished one.
      if (startDate == today) {
        final todayRows = await _actionRepository.getForDate(today);
        final closedToday = todayRows.any(
          (a) =>
              a.goalId == goal.id &&
              (a.status == DailyActionStatus.completed ||
                  a.status == DailyActionStatus.skipped),
        );
        if (closedToday) startDate = today.add(const Duration(days: 1));
      }
      // A habit with no end date is replanned into a rolling window that
      // always reaches the horizon; a finite one stops at its end date.
      final endDate = _horizon.planningEnd(goal, now);
      if (startDate.isAfter(endDate)) {
        return null;
      }
      final plan = _planningService.planRecurring(
        goalId: goal.id,
        startDate: goal.startDate,
        endDate: endDate,
        frequency: goal.frequency!,
        period: goal.period!,
        durationMinutes: goal.durationMinutes,
        availableWeekdays: goal.availableWeekdays,
      );
      await _actionRepository.replaceFuture(goal.id, startDate, plan.actions);
      return null;
    }

    final endDate = goal.deadline ?? goal.endDate;
    final target = goal.targetValue;
    final unit = goal.unit;
    if (goal.type != GoalType.quantitative ||
        endDate == null ||
        target == null ||
        unit == null ||
        goal.currentValue >= target) {
      return null;
    }
    final today = _calendarDate(DateTime.now());
    var startDate = _calendarDate(fromDate ?? today);
    final goalStart = _calendarDate(goal.startDate);
    if (goalStart.isAfter(startDate)) {
      startDate = goalStart;
    }
    if (startDate.isAfter(_calendarDate(endDate))) {
      return null;
    }
    final existingActions = await _actionRepository.getForDateRange(
      startDate,
      endDate,
    );
    // A day the user already worked or deliberately moved work off ("move
    // off today" leaves rescheduled rows) is decided: replanning must not
    // rebuild it, or an undo/edit silently brings the moved lessons back.
    final hasCompletedStartDate = existingActions.any(
      (action) =>
          action.goalId == goal.id &&
          action.actionDate == startDate &&
          (action.status == DailyActionStatus.completed ||
              action.status == DailyActionStatus.skipped ||
              action.status == DailyActionStatus.rescheduled),
    );
    var outstandingToday = 0.0;
    if (hasCompletedStartDate) {
      for (final a in existingActions.where(
        (a) =>
            a.goalId == goal.id &&
            a.actionDate == startDate &&
            (a.status == DailyActionStatus.planned ||
                a.status == DailyActionStatus.missed),
      )) {
        outstandingToday += a.plannedValue - a.completedValue;
      }
      startDate = startDate.add(const Duration(days: 1));
      if (startDate.isAfter(_calendarDate(endDate))) {
        return null;
      }
    }
    final input = GoalPlanningInput(
      goalId: goal.id,
      startDate: startDate,
      endDate: endDate,
      targetAmount: target,
      currentAmount: goal.currentValue + outstandingToday,
      availableWeekdays: goal.availableWeekdays,
      dailyCap: goal.dailyCap,
      unit: unit,
    );
    final partial = _shortfallService.plan(input);
    if (partial != null) {
      await _actionRepository.replaceFuture(
        goal.id,
        startDate,
        partial.actions,
      );
      return partial.shortfall;
    }
    final plan = _planningService.plan(input);
    await _actionRepository.replaceFuture(goal.id, startDate, plan.actions);
    return null;
  }

  Future<void> _reloadCurrentRange() async {
    final start = state.startDate;
    final end = state.endDate;
    if (start == null || end == null) {
      return;
    }
    await _applyPriorityBudget();
    final allowed = (await _goalRepository.getGoals())
        .where(
          (g) =>
              (g.status == GoalStatus.active ||
                  g.status == GoalStatus.completed) &&
              !g.needsReview,
        )
        .map((g) => g.id)
        .toSet();
    final actions = (await _actionRepository.getForDateRange(
      start,
      end,
    )).where((a) => allowed.contains(a.goalId)).toList();
    emit(
      state.copyWith(
        status: DailyActionStatusState.loaded,
        actions: actions,
        clearError: true,
      ),
    );
  }

  /// When the "priority scheduling" setting is on and a daily time budget
  /// is set, rebalances the existing per-goal plans against the shared
  /// budget: a day over budget gives back only its excess minutes, taken
  /// from the lowest-priority goal with known minutes, and moved units land
  /// on the nearest later day with cap and budget room. Recurring habit
  /// minutes stay pinned, and completed or skipped actions are never
  /// touched. Work that no longer fits before its deadline surfaces as
  /// [DailyActionState.scheduleConflicts].
  Future<void> _applyPriorityBudget() async {
    final repository = _actionRepository;
    if (repository is! SqliteDailyActionRepository) return;
    final db = await repository.database;
    final settings = await db.query(
      'app_settings',
      where: "key IN ('priority_scheduling', 'daily_minutes')",
    );
    final values = <String, String>{
      for (final row in settings)
        row['key'] as String: row['value'] as String,
    };
    if (values['priority_scheduling'] == '0') return;
    final budget = double.tryParse(values['daily_minutes'] ?? '');
    if (budget == null) {
      if (state.scheduleConflicts.isNotEmpty) {
        emit(state.copyWith(scheduleConflicts: const []));
      }
      return;
    }
    final goals = await _goalRepository.getGoals();
    final today = _calendarDate(DateTime.now());
    final goalById = {for (final goal in goals) goal.id: goal};
    // Only goals with known minutes spend budget or move; the rest keep
    // the plan the single-goal planner gave them.
    final eligible = goals
        .where(
          (g) =>
              g.type == GoalType.quantitative &&
              g.status == GoalStatus.active &&
              !g.needsReview &&
              g.minutesPerUnit != null &&
              (g.deadline ?? g.endDate) != null &&
              !_calendarDate((g.deadline ?? g.endDate)!).isBefore(today),
        )
        .toList();
    var horizonEnd = today;
    for (final goal in goals) {
      final end = goal.type == GoalType.recurring
          ? goal.endDate
          : (goal.deadline ?? goal.endDate);
      if (end != null) {
        final day = _calendarDate(end);
        if (day.isAfter(horizonEnd)) horizonEnd = day;
      }
    }
    final future = await repository.getForDateRange(today, horizonEnd);
    bool isPending(DailyAction a) =>
        a.status == DailyActionStatus.planned ||
        a.status == DailyActionStatus.missed;
    // A day holding a completed or skipped row for a goal is locked: its
    // action id is taken, so no new planned row can be written there.
    final lockedToday = <String>{
      for (final a in future)
        if (a.actionDate == today &&
            (a.status == DailyActionStatus.completed ||
                a.status == DailyActionStatus.skipped))
          a.goalId,
    };
    // Reserved minutes never move: habit durations, plus units still owed
    // on a locked day.
    final reserved = <DateTime, double>{};
    void reserve(DateTime day, double minutes) => reserved.update(
        _calendarDate(day),
        (value) => value + minutes,
        ifAbsent: () => minutes);
    for (final action in future) {
      if (!isPending(action)) continue;
      final goal = goalById[action.goalId];
      if (goal == null) continue;
      if (goal.type == GoalType.recurring && goal.durationMinutes != null) {
        reserve(action.actionDate, action.plannedValue);
      } else if (action.actionDate == today &&
          lockedToday.contains(goal.id) &&
          goal.minutesPerUnit != null) {
        reserve(today, action.plannedValue * goal.minutesPerUnit!);
      }
    }
    final schedulable = <SchedulableGoal>[];
    for (final goal in eligible) {
      final startDate = lockedToday.contains(goal.id)
          ? today.add(const Duration(days: 1))
          : today;
      final endDate = _calendarDate((goal.deadline ?? goal.endDate)!);
      if (startDate.isAfter(endDate)) continue;
      final placed = <DateTime, int>{};
      var totalUnits = 0.0;
      // Units owed by the goal count every pending row from today on,
      // including today's locked rows, which are excluded from placement
      // but still hold real work.
      var owedUnits = 0.0;
      for (final action in future) {
        if (action.goalId != goal.id || !isPending(action)) continue;
        owedUnits += action.plannedValue;
        if (action.actionDate.isBefore(startDate)) continue;
        totalUnits += action.plannedValue;
        final cents = (action.plannedValue * 100).round();
        placed.update(
          _calendarDate(action.actionDate),
          (value) => value + cents,
          ifAbsent: () => cents,
        );
      }
      // Units an earlier conflict could not place are still owed by the
      // goal: its remaining total (target minus progress) exceeds what its
      // rows currently hold. Hand the difference to the scheduler so the
      // missing units return when the budget has room again, instead of
      // staying silently dropped.
      int? initialUnplacedCents;
      final target = goal.targetValue;
      if (target != null) {
        final remainingCents = ((target - goal.currentValue) * 100).round();
        final owed = remainingCents - (owedUnits * 100).round();
        if (owed > 0) initialUnplacedCents = owed;
      }
      if (placed.isEmpty && initialUnplacedCents == null) continue;
      // Per-day rounding of repeating fractions (4 over 3 days) loses
      // cents; reconcile the total so rewrites never leak units.
      final diff =
          (totalUnits * 100).round() -
          placed.values.fold<int>(0, (sum, cents) => sum + cents);
      if (diff != 0) {
        final lastDay = placed.keys.reduce(
          (a, b) => a.isAfter(b) ? a : b,
        );
        placed[lastDay] = placed[lastDay]! + diff;
        if (placed[lastDay]! <= 0) placed.remove(lastDay);
      }
      schedulable.add(
        SchedulableGoal(
          id: goal.id,
          title: goal.title,
          startDate: startDate,
          endDate: endDate,
          remainingUnits: 0,
          unit: goal.unit ?? '',
          priority: goal.priority,
          minutesPerUnit: goal.minutesPerUnit,
          splitUnits: goal.splitUnits,
          dailyCap: goal.dailyCap,
          availableWeekdays: goal.availableWeekdays,
          initialPlacedCents: placed,
          initialUnplacedCents: initialUnplacedCents,
        ),
      );
    }
    if (schedulable.isEmpty) {
      if (state.scheduleConflicts.isNotEmpty) {
        emit(state.copyWith(scheduleConflicts: const []));
      }
      return;
    }
    final result = PrioritySchedulingService().schedule(
      goals: schedulable,
      dailyBudgetMinutes: budget,
      reservedMinutes: reserved,
    );
    for (final goal in schedulable) {
      // Skip the rewrite when the budget pass left the goal untouched, so
      // quiet refreshes do not churn rows.
      final rewritten = <DateTime, int>{};
      for (final action in result.actionsByGoal[goal.id]!) {
        rewritten.update(
          _calendarDate(action.actionDate),
          (value) => value + (action.plannedValue * 100).round(),
          ifAbsent: () => (action.plannedValue * 100).round(),
        );
      }
      final before = goal.initialPlacedCents!;
      final unchanged =
          rewritten.length == before.length &&
          rewritten.entries.every(
            (entry) => before[entry.key] == entry.value,
          );
      if (unchanged) continue;
      await repository.replaceFuture(
        goal.id,
        goal.startDate,
        result.actionsByGoal[goal.id]!,
      );
    }
    emit(state.copyWith(scheduleConflicts: result.conflicts));
  }

  Future<void> _run(Future<void> Function() operation) async {
    emit(
      state.copyWith(status: DailyActionStatusState.loading, clearError: true),
    );
    try {
      await operation();
    } catch (error) {
      // The cubit can be closed while a database operation is still in
      // flight (app teardown); emitting then would throw StateError.
      if (isClosed) return;
      emit(
        state.copyWith(
          status: DailyActionStatusState.failure,
          errorMessage: 'Unable to update daily actions: $error',
        ),
      );
    }
  }

  DateTime _calendarDate(DateTime value) {
    return DateTime.utc(value.year, value.month, value.day);
  }
}
