import 'package:trajectory/features/Goals/data/models/models.dart';

enum GoalStatusState { initial, loading, loaded, failure }

enum GoalScheduleStatus { completed, onTrack, atRisk, offTrack }

extension GoalScheduleStatusLabel on GoalScheduleStatus {
  String get label {
    switch (this) {
      case GoalScheduleStatus.completed:
        return 'Completed';
      case GoalScheduleStatus.onTrack:
        return 'On track';
      case GoalScheduleStatus.atRisk:
        return 'At risk';
      case GoalScheduleStatus.offTrack:
        return 'Off track';
    }
  }
}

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

  GoalScheduleStatus scheduleStatus(Goal goal) {
    if (goal.type != GoalType.quantitative || goal.targetValue == null) {
      return goal.isCompleted
          ? GoalScheduleStatus.completed
          : GoalScheduleStatus.onTrack;
    }
    if (goal.currentValue >= goal.targetValue!) {
      return GoalScheduleStatus.completed;
    }
    final dueDate = goal.deadline ?? goal.endDate;
    if (dueDate == null) {
      return GoalScheduleStatus.onTrack;
    }
    final today = _calendarDate(DateTime.now());
    final start = _calendarDate(goal.startDate);
    final totalDays = dueDate.difference(start).inDays + 1;
    final elapsedDays = today.difference(start).inDays + 1;
    final expected = totalDays <= 0
        ? 0
        : (elapsedDays.clamp(0, totalDays) / totalDays);
    final onTrack = goal.progress >= expected;
    if (onTrack) {
      return GoalScheduleStatus.onTrack;
    }
    final daysUntilDue = _calendarDate(dueDate).difference(today).inDays;
    return daysUntilDue <= 7
        ? GoalScheduleStatus.atRisk
        : GoalScheduleStatus.offTrack;
  }

  DateTime _calendarDate(DateTime value) {
    return DateTime.utc(value.year, value.month, value.day);
  }
}
