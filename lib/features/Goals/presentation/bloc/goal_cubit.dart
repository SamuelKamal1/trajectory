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

  void selectFilter(int index) {
    emit(state.copyWith(selectedFilter: index));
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
      await _repository.saveGoal(_goalWithPlanTarget(goal, plan));
      if (plan != null) {
        await _actionRepository.generateMissing(plan.actions);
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

  Future<void> updateGoal(Goal goal) async {
    await _run(() async {
      final plan = _planIfSupported(goal);
      final savedGoal = _goalWithPlanTarget(goal, plan);
      await _repository.saveGoal(savedGoal);
      final goals = [...state.goals];
      final index = goals.indexWhere(
        (currentGoal) => currentGoal.id == savedGoal.id,
      );
      if (index == -1) {
        goals.add(savedGoal);
      } else {
        goals[index] = savedGoal;
      }
      emit(
        state.copyWith(
          status: GoalStatusState.loaded,
          goals: goals,
          clearError: true,
        ),
      );
      if (plan != null) {
        await _actionRepository.replaceFuture(
          goal.id,
          _calendarDate(DateTime.now()),
          plan.actions,
        );
      }
    });
  }

  Goal _goalWithPlanTarget(Goal goal, GoalPlanningResult? plan) {
    if (goal.type != GoalType.recurring || plan == null) {
      return goal;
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
      if (goal.type != GoalType.recurring || goal.targetValue != null) {
        continue;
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

  GoalPlanningResult? _planIfSupported(Goal goal) {
    if (goal.type == GoalType.recurring) {
      final frequency = goal.frequency;
      final period = goal.period;
      final endDate = goal.endDate;
      if (frequency == null || period == null || endDate == null) {
        throw ArgumentError(
          'Recurring goals require frequency, period, and end date',
        );
      }
      return _planningService.planRecurring(
        goalId: goal.id,
        startDate: goal.startDate,
        endDate: endDate,
        frequency: frequency,
        period: period,
        durationMinutes: goal.durationMinutes,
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
    return _planningService.plan(
      GoalPlanningInput(
        goalId: goal.id,
        startDate: goal.startDate,
        endDate: endDate,
        targetAmount: target,
        currentAmount: goal.currentValue,
        unit: unit,
      ),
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
      await _repository.saveGoal(
        goal.copyWith(currentValue: currentValue, status: status),
      );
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

  Future<void> updateStatus(String id, GoalStatus status) async {
    await _run(() async {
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

      await _repository.saveGoal(goal.copyWith(status: status));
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

  Future<void> _run(Future<void> Function() operation) async {
    emit(state.copyWith(status: GoalStatusState.loading, clearError: true));
    try {
      await operation();
    } catch (error) {
      emit(
        state.copyWith(
          status: GoalStatusState.failure,
          errorMessage: 'Unable to update goals: $error',
        ),
      );
    }
  }
}
