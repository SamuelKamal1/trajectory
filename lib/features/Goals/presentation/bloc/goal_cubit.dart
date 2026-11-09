import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_state.dart';

class GoalCubit extends Cubit<GoalState> {
  GoalCubit({GoalRepository? repository})
    : _repository = repository ?? SqliteGoalRepository(),
      super(const GoalState());

  final GoalRepository _repository;

  void selectFilter(int index) {
    emit(state.copyWith(selectedFilter: index));
  }

  Future<void> loadGoals() async {
    await _run(() async {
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

  Future<void> addGoal(Goal goal) async {
    await _run(() async {
      await _repository.saveGoal(goal);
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
      await _repository.saveGoal(goal);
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
