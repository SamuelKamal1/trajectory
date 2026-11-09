import 'package:trajectory/features/Goals/data/models/models.dart';

enum GoalStatusState { initial, loading, loaded, failure }

class GoalState {
  const GoalState({
    this.status = GoalStatusState.initial,
    this.goals = const [],
    this.selectedFilter = 0,
    this.errorMessage,
  });

  final GoalStatusState status;
  final List<Goal> goals;
  final int selectedFilter;
  final String? errorMessage;

  bool get isLoading => status == GoalStatusState.loading;

  List<Goal> get filteredGoals {
    return goalsForFilter(selectedFilter);
  }

  List<Goal> goalsForFilter(int filter) {
    if (filter == 0) {
      return goals;
    }

    return goals.where((goal) {
      final expectedProgress = _expectedProgress(goal);
      final isOnTrack = goal.isCompleted || goal.progress >= expectedProgress;
      final isAtRisk =
          !isOnTrack &&
          _daysUntilDue(goal) != null &&
          _daysUntilDue(goal)! <= 7;

      switch (filter) {
        case 1:
          return isOnTrack;
        case 2:
          return !isOnTrack && !isAtRisk;
        case 3:
          return isAtRisk;
        default:
          return true;
      }
    }).toList();
  }

  GoalState copyWith({
    GoalStatusState? status,
    List<Goal>? goals,
    int? selectedFilter,
    String? errorMessage,
    bool clearError = false,
  }) {
    return GoalState(
      status: status ?? this.status,
      goals: goals ?? this.goals,
      selectedFilter: selectedFilter ?? this.selectedFilter,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }

  double _expectedProgress(Goal goal) {
    final dueDate = goal.deadline ?? goal.endDate;
    if (dueDate == null) {
      return 0.5;
    }

    final totalDuration = dueDate.difference(goal.startDate).inSeconds;
    if (totalDuration <= 0) {
      return goal.isCompleted ? 1 : 0;
    }

    final elapsed = DateTime.now().toUtc().difference(goal.startDate).inSeconds;
    return (elapsed / totalDuration).clamp(0, 1).toDouble();
  }

  int? _daysUntilDue(Goal goal) {
    final dueDate = goal.deadline ?? goal.endDate;
    if (dueDate == null) {
      return null;
    }
    return dueDate.difference(DateTime.now().toUtc()).inDays;
  }
}
