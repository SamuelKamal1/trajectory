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
}
