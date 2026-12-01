import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_state.dart';

class GoalCubit extends Cubit<GoalState> {
  GoalCubit({
    GoalRepository? repository,
    DailyActionRepository? actionRepository,
    GoalPlanningService? planningService,
  }) : _repository = repository ?? SqliteGoalRepository(),
       _actionRepository = actionRepository ?? SqliteDailyActionRepository(),
       _planningService = planningService ?? GoalPlanningService(),
       super(const GoalState());

  final GoalRepository _repository;
  final DailyActionRepository _actionRepository;
  final GoalPlanningService _planningService;
  static const RecurringHorizon _horizon = RecurringHorizon();

  void selectFilter(int index) {
    emit(state.copyWith(selectedFilter: index));
  }

  /// Dismisses feedback without changing saved goals or retrying a failed edit.
  void dismissError() {
    emit(state.copyWith(clearError: true));
  }

  Future<void> loadGoals() async {
    await _run(() async {
      var goals = await _repository.getGoals();
      goals = await _ensureRecurringTargets(goals);
      emit(
        state.copyWith(
          status: GoalStatusState.loaded,
          goals: goals,
          clearError: true,
        ),
      );
    });
  }

  Future<void> addGoal(Goal goal) async {
    await _run(() async {
      final plan = _planIfSupported(goal);
      final repository = _repository;
      if (repository is SqliteGoalRepository) {
        await repository.saveWithPlan(
          _goalWithPlanTarget(goal, plan),
          actions: plan?.actions,
        );
      } else {
        await repository.saveGoal(_goalWithPlanTarget(goal, plan));
        if (plan != null) await _actionRepository.generateMissing(plan.actions);
      }
      final goals = await _repository.getGoals();
      emit(
        state.copyWith(
          status: GoalStatusState.loaded,
          goals: goals,
          clearError: true,
        ),
      );
    }, goalType: goal.type);
  }

  Future<void> updateGoal(Goal goal) async {
    await _run(() async {
      final existing = (await _repository.getGoals())
          .where((g) => g.id == goal.id)
          .firstOrNull;
      if (existing != null &&
          (existing.currentValue > 0 ||
              (await _actionRepository.getForGoal(
                goal.id,
              )).any((a) => a.completedValue > 0)) &&
          (existing.type != goal.type ||
              existing.unit != goal.unit ||
              existing.durationMinutes != goal.durationMinutes)) {
        throw StateError('historyUnitLocked');
      }
      if (existing?.needsReview ?? false) {
        throw StateError('progressNeedsReview');
      }
      // An edit that does not change a habit's schedule must not add or
      // remove sessions: the rows stay as they are and only the end date
      // trims or extends them.
      final repo = _repository;
      if (existing != null &&
          repo is SqliteGoalRepository &&
          _keepsHabitSessions(existing, goal)) {
        final plan = _planIfSupported(goal, forUpdate: true);
        await repo.saveHabitEdit(
          _goalWithPlanTarget(goal, plan),
          plannedActions: plan?.actions ?? const [],
          trimAfter: goal.endDate,
        );
        emit(
          state.copyWith(
            status: GoalStatusState.loaded,
            goals: await _repository.getGoals(),
            clearError: true,
          ),
        );
        return;
      }
      // Match the skip planner's closed-today rule: once today has a
      // completed or skipped action, today's rows stay as they are and
      // only tomorrow onwards is replanned. Without this, editing a goal
      // (e.g. shortening the deadline back after an approved skip
      // extension) re-dealt today a full fresh share on top of what was
      // already done, adding extra tasks to Today.
      final today = _calendarDate(DateTime.now());
      final todayActions =
          (await _actionRepository.getForDateRange(today, today))
              .where((a) => a.goalId == goal.id)
              .toList();
      final closedToday = todayActions.any(
        (a) =>
            a.status == DailyActionStatus.completed ||
            a.status == DailyActionStatus.skipped,
      );
      final reservedToday = closedToday
          ? todayActions
                .where(
                  (a) =>
                      a.status == DailyActionStatus.planned ||
                      a.status == DailyActionStatus.missed,
                )
                .fold<double>(
                  0,
                  (sum, a) => sum + a.plannedValue - a.completedValue,
                )
          : 0.0;
      // A quantity goal only keeps today closed when there is a future day
      // to plan into: with the deadline on today itself, remaining work has
      // nowhere else to go, so today is replanned as before. A habit has no
      // amount to move, only a fixed number of sessions per day, so a
      // closed today always stays closed, even when the habit ends today or
      // has no end date. Without it, saving an edit after completing today
      // (or giving an ongoing habit an end date of today) added a second
      // session.
      final goalEnd = goal.deadline ?? goal.endDate;
      final tomorrow = today.add(const Duration(days: 1));
      final hasFutureDay = goal.type == GoalType.recurring
          ? true
          : goalEnd != null && !_calendarDate(goalEnd).isBefore(tomorrow);
      final keepClosedToday = closedToday && hasFutureDay;
      final plan = _planIfSupported(
        goal,
        forUpdate: true,
        startDateOverride: keepClosedToday ? tomorrow : null,
        currentAmountOverride: keepClosedToday
            ? goal.currentValue + reservedToday
            : null,
      );
      // _goalWithPlanTarget recomputes completion for quantitative goals:
      // raising the target reopens the goal, lowering it completes it.
      final savedGoal = _goalWithPlanTarget(goal, plan);
      final repository = _repository;
      if (repository is SqliteGoalRepository) {
        await repository.saveWithPlan(
          savedGoal,
          actions: plan?.actions,
          replace: true,
          previous: existing,
          replaceFrom: keepClosedToday ? tomorrow : null,
        );
      } else {
        if (existing != null && goal.currentValue != existing.currentValue) {
          await updateProgress(goal.id, goal.currentValue);
          if (state.errorMessage != null) throw StateError(state.errorMessage!);
        }
        await repository.saveGoal(savedGoal);
        await _actionRepository.replaceFuture(
          goal.id,
          _calendarDate(DateTime.now()),
          plan?.actions ?? [],
        );
      }
      emit(
        state.copyWith(
          status: GoalStatusState.loaded,
          goals: await _repository.getGoals(),
          clearError: true,
        ),
      );
    }, goalType: goal.type);
  }

  /// True when [edited] is the same habit schedule as [existing]: only
  /// text, the end date or the like changed, not how many sessions happen
  /// or when they start.
  bool _keepsHabitSessions(Goal existing, Goal edited) {
    if (existing.type != GoalType.recurring ||
        edited.type != GoalType.recurring) {
      return false;
    }
    if (existing.frequency != edited.frequency ||
        existing.period != edited.period ||
        existing.durationMinutes != edited.durationMinutes ||
        _calendarDate(existing.startDate) != _calendarDate(edited.startDate)) {
      return false;
    }
    final a = [...existing.availableWeekdays]..sort();
    final b = [...edited.availableWeekdays]..sort();
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  Goal _goalWithPlanTarget(Goal goal, GoalPlanningResult? plan) {
    if (goal.type != GoalType.recurring || plan == null) {
      if (goal.type == GoalType.quantitative &&
          goal.targetValue != null &&
          (goal.status == GoalStatus.active ||
              goal.status == GoalStatus.completed)) {
        return goal.copyWith(
          status: goal.currentValue >= goal.targetValue!
              ? GoalStatus.completed
              : GoalStatus.active,
        );
      }
      return goal;
    }
    // An ongoing habit has no fixed amount of work: its window keeps moving,
    // so a saved total would block completing sessions once the window's
    // total is reached. Only habits with an end date keep a plan total.
    if (goal.endDate == null) {
      return goal.targetValue == null
          ? goal
          : goal.copyWith(clearTargetValue: true);
    }
    return goal.copyWith(
      targetValue: plan.remainingAmount < goal.currentValue
          ? goal.currentValue
          : plan.remainingAmount,
    );
  }

  Future<List<Goal>> _ensureRecurringTargets(List<Goal> goals) async {
    final updatedGoals = [...goals];
    for (final goal in goals) {
      if (goal.needsReview) continue;
      if (goal.type != GoalType.recurring) {
        final normalized = _goalWithPlanTarget(goal, null);
        if (normalized.status != goal.status) {
          await _repository.saveGoal(normalized);
        }
        updatedGoals[updatedGoals.indexOf(goal)] = normalized;
        continue;
      }
      // A recurring goal finishes when its last planned action is done.
      // Complete it on load as well, so goals finished through skips or
      // older builds stop counting as active. A habit with no end date never
      // finishes that way: its window only ever runs out until the next
      // refresh, which is not the habit ending.
      if (goal.status == GoalStatus.active && goal.endDate != null) {
        // A habit whose end date has passed is finished, whatever is left
        // open: missed sessions stay in its history and in its adherence,
        // but they no longer keep it active.
        if (_calendarDate(goal.endDate!).isBefore(
          _calendarDate(DateTime.now()),
        )) {
          final done = goal.copyWith(status: GoalStatus.completed);
          await _repository.saveGoal(done);
          updatedGoals[updatedGoals.indexOf(goal)] = done;
          continue;
        }
        // Counts only: the goal's rows are not read here, so a habit with
        // years of history costs the same as a new one.
        final repository = _actionRepository;
        final counts = repository is SqliteDailyActionRepository
            ? await repository.actionCounts(goal.id)
            : _countActions(await repository.getForGoal(goal.id));
        if (counts.total > 0 && counts.open == 0) {
          final done = goal.copyWith(status: GoalStatus.completed);
          await _repository.saveGoal(done);
          updatedGoals[updatedGoals.indexOf(goal)] = done;
          continue;
        }
      }
      final plan = _planIfSupported(goal);
      if (plan != null) {
        final updatedGoal = _goalWithPlanTarget(goal, plan);
        await _repository.saveGoal(updatedGoal);
        updatedGoals[updatedGoals.indexOf(goal)] = updatedGoal;
      }
    }
    return updatedGoals;
  }

  GoalPlanningResult? _planIfSupported(
    Goal goal, {
    bool forUpdate = false,
    DateTime? startDateOverride,
    double? currentAmountOverride,
  }) {
    if (goal.needsReview) return null;
    if (goal.type == GoalType.recurring) {
      final frequency = goal.frequency;
      final period = goal.period;
      if (frequency == null || period == null) {
        throw ArgumentError(
          'Recurring goals require frequency and period',
        );
      }
      // A habit with no end date is planned in a rolling window that always
      // reaches the horizon, so its sessions never run out.
      final today = DateTime.now();
      final startDate = goal.endDate == null
          ? _horizon.rollingStart(goal, today)
          : goal.startDate;
      return _planningService.planRecurring(
        goalId: goal.id,
        startDate: startDate,
        endDate: _horizon.planningEnd(goal, today),
        frequency: frequency,
        period: period,
        durationMinutes: goal.durationMinutes,
        availableWeekdays: goal.availableWeekdays,
      );
    }
    if (goal.type != GoalType.quantitative) {
      return null;
    }
    final target = goal.targetValue;
    final unit = goal.unit;
    final endDate = goal.deadline ?? goal.endDate;
    if (target == null || target <= 0) {
      throw ArgumentError(
        'Quantitative goals require a target greater than zero',
      );
    }
    if (unit == null || unit.trim().isEmpty) {
      throw ArgumentError('Quantitative goals require a unit');
    }
    if (endDate == null) {
      throw ArgumentError('Quantitative goals require a deadline or end date');
    }
    if (goal.currentValue >= target) {
      return null;
    }
    final today = _calendarDate(DateTime.now());
    return _planningService.plan(
      GoalPlanningInput(
        goalId: goal.id,
        // An update replaces every future action, so it must plan from
        // today: splitting over the original start date would shrink every
        // future amount and under-plan the remaining work. A new goal keeps
        // its full range so past days are recorded as history.
        startDate:
            startDateOverride ??
            ((forUpdate ||
                        goal.dailyCap != null ||
                        goal.availableWeekdays.isNotEmpty) &&
                    goal.startDate.isBefore(today)
                ? today
                : goal.startDate),
        endDate: endDate,
        targetAmount: target,
        currentAmount: currentAmountOverride ?? goal.currentValue,
        availableWeekdays: goal.availableWeekdays,
        dailyCap: goal.dailyCap,
        unit: unit,
      ),
    );
  }

  ({int total, int open}) _countActions(List<DailyAction> actions) {
    return (
      total: actions.length,
      open: actions
          .where(
            (action) =>
                action.status == DailyActionStatus.planned ||
                action.status == DailyActionStatus.missed ||
                action.status == DailyActionStatus.rescheduled,
          )
          .length,
    );
  }

  DateTime _calendarDate(DateTime value) {
    return DateTime.utc(value.year, value.month, value.day);
  }

  Future<void> updateProgress(String id, double currentValue) async {
    await _run(() async {
      if (currentValue < 0) {
        throw ArgumentError.value(
          currentValue,
          'currentValue',
          'Current value cannot be negative',
        );
      }

      Goal? goal;
      for (final item in state.goals) {
        if (item.id == id) {
          goal = item;
          break;
        }
      }
      if (goal == null) {
        throw StateError('Goal not found');
      }

      final status =
          goal.type == GoalType.quantitative &&
              goal.targetValue != null &&
              currentValue >= goal.targetValue!
          ? GoalStatus.completed
          : goal.status == GoalStatus.completed
          ? GoalStatus.active
          : goal.status;
      final updated = goal.copyWith(
        currentValue: currentValue,
        status: status,
        needsReview: false,
      );
      final repository = _repository;
      if (repository is SqliteGoalRepository) {
        final database = await repository.database;
        await database.transaction((txn) async {
          await txn.insert('progress_adjustments', {
            'goal_id': id,
            'previous_value': goal!.needsReview ? null : goal.currentValue,
            'new_value': currentValue,
            'was_unverified': goal.needsReview ? 1 : 0,
            'created_at': DateTime.now().toUtc().toIso8601String(),
          });
          await txn.update(
            'goals',
            updated.toMap(),
            where: 'id = ?',
            whereArgs: [id],
          );
          await txn.update(
            'daily_actions',
            {'progress_credit': 0},
            where: 'goal_id = ?',
            whereArgs: [id],
          );
        });
      } else {
        await repository.saveGoal(updated);
      }
      // A goal completed from the manual progress dialog must not keep its
      // future planned actions: the generation and recovery passes all skip
      // non-active goals, so without this cleanup the leftover rows keep
      // surfacing as ordinary tasks on the coming days for a finished goal.
      if (status == GoalStatus.completed && goal.status != GoalStatus.completed) {
        await _actionRepository.replaceFuture(
          goal.id,
          _calendarDate(DateTime.now()),
          const [],
        );
      }
      final goals = await _repository.getGoals();
      emit(
        state.copyWith(
          status: GoalStatusState.loaded,
          goals: goals,
          clearError: true,
        ),
      );
    });
  }

  Future<void> deleteGoal(String id) async {
    await _run(() async {
      await _repository.deleteGoal(id);
      emit(
        state.copyWith(
          status: GoalStatusState.loaded,
          goals: state.goals.where((goal) => goal.id != id).toList(),
          clearError: true,
        ),
      );
    });
  }

  Future<void> _run(
    Future<void> Function() operation, {
    GoalType? goalType,
  }) async {
    emit(state.copyWith(status: GoalStatusState.loading, clearError: true));
    try {
      await operation();
    } catch (error) {
      emit(
        state.copyWith(
          status: GoalStatusState.failure,
          errorMessage: goalType == GoalType.quantitative &&
                  error.toString().contains('planInfeasible')
              ? 'planInfeasible:quantitative'
              : 'Unable to update goals: $error',
        ),
      );
    }
  }
}
