import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';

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

  Future<void> loadToday() async {
    await _run(() async {
      final today = _calendarDate(DateTime.now());
      final goals = await _goalRepository.getGoals();
      var firstDate = today;
      for (final goal in goals) {
        final start = _calendarDate(goal.startDate);
        if (start.isBefore(firstDate)) {
          firstDate = start;
        }
      }
      await generateMissingActions();
      final actions = await _actionRepository.getForDateRange(firstDate, today);
      emit(
        state.copyWith(
          status: DailyActionStatusState.loaded,
          actions: actions,
          startDate: firstDate,
          endDate: today,
          clearError: true,
        ),
      );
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

  Future<void> generateMissingActions() async {
    final goals = await _goalRepository.getGoals();
    final actions = <DailyAction>[];
    for (final goal in goals) {
      final endDate = goal.deadline ?? goal.endDate;
      final target = goal.targetValue;
      final unit = goal.unit;
      if (goal.type != GoalType.quantitative ||
          endDate == null ||
          target == null ||
          unit == null ||
          goal.currentValue >= target) {
        continue;
      }

      final plan = _planningService.plan(
        GoalPlanningInput(
          goalId: goal.id,
          startDate: goal.startDate,
          endDate: endDate,
          targetAmount: target,
          currentAmount: goal.currentValue,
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
      await _reloadCurrentRange();
    });
  }

  Future<void> undoAction(String id) async {
    await _run(() async {
      await _actionRepository.undo(id);
      await _reloadCurrentRange();
    });
  }

  Future<void> skipAction(String id) async {
    await _run(() async {
      await _actionRepository.skip(id);
      await _reloadCurrentRange();
    });
  }

  Future<void> recalculateFutureActions() async {
    await _run(() async {
      await generateMissingActions();
      await _reloadCurrentRange();
    });
  }

  Future<void> _reloadCurrentRange() async {
    final start = state.startDate;
    final end = state.endDate;
    if (start == null || end == null) {
      return;
    }
    final actions = await _actionRepository.getForDateRange(start, end);
    emit(
      state.copyWith(
        status: DailyActionStatusState.loaded,
        actions: actions,
        clearError: true,
      ),
    );
  }

  Future<void> _run(Future<void> Function() operation) async {
    emit(
      state.copyWith(status: DailyActionStatusState.loading, clearError: true),
    );
    try {
      await operation();
    } catch (error) {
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
