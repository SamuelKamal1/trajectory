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

  /// Goals that count toward summaries: active and not needing review.
  /// Completed goals are no longer being worked on, so they must not
  /// appear in progress averages or status buckets.
  List<Goal> get summaryCountedGoals {
    return goals
        .where(
          (goal) => !goal.needsReview && goal.status == GoalStatus.active,
        )
        .toList();
  }

  /// Goals that feed the progress average shown on Home and in the Goals
  /// banner: [summaryCountedGoals] minus habits with nothing due yet. Such a
  /// habit has no rate (its tile shows a dash), so it neither lifts nor
  /// drags the average.
  List<Goal> get averagedGoals => goalsForAverage(goals);

  /// Finished goals, shown in their own bucket on home and under the
  /// "Completed" chip on the goals screen.
  List<Goal> get completedGoals {
    return goals.where((goal) => goal.isCompleted).toList();
  }

  /// Active goals whose schedule status is [bucket], computed with the
  /// same [scheduleStatus] the goal tiles display, so a summary bucket
  /// can never contradict a tile.
  int countWithStatus(GoalScheduleStatus bucket) {
    return summaryCountedGoals
        .where((goal) => scheduleStatus(goal) == bucket)
        .length;
  }

  List<Goal> goalsForFilter(int filter) {
    if (filter == 0) {
      return goals;
    }
    // Completed goals have their own chip.
    if (filter == 4) {
      return completedGoals;
    }

    return goals.where((goal) {
      if (goal.needsReview) return false;
      // Only goals currently being worked on belong in a status chip:
      // a completed goal under "On track" reads as a wrong count.
      // Completed goals remain visible under "All" and "Completed".
      // Single source of truth: the same scheduleStatus the goal tiles
      // display, so chips can never contradict a tile's status.
      if (goal.status != GoalStatus.active) return false;
      final status = scheduleStatus(goal);
      switch (filter) {
        case 1:
          return status == GoalScheduleStatus.onTrack;
        case 2:
          return status == GoalScheduleStatus.offTrack;
        case 3:
          return status == GoalScheduleStatus.atRisk;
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

  GoalScheduleStatus scheduleStatus(Goal goal) {
    if (goal.type == GoalType.recurring) {
      if (goal.isCompleted) return GoalScheduleStatus.completed;
      // Nothing has been due yet, so there is nothing to be behind on.
      if (goal.showsAdherenceDash) return GoalScheduleStatus.onTrack;
      return goal.progress >= 1
          ? GoalScheduleStatus.onTrack
          : GoalScheduleStatus.offTrack;
    }
    if (goal.targetValue == null) {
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
    var totalDays = 0;
    var elapsedDays = 0;
    for (
      var day = start;
      !day.isAfter(dueDate);
      day = day.add(const Duration(days: 1))
    ) {
      if (goal.availableWeekdays.isEmpty ||
          goal.availableWeekdays.contains(day.weekday)) {
        totalDays++;
        if (day.isBefore(today)) elapsedDays++;
      }
    }
    final expected = totalDays <= 0
        ? 0
        : (elapsedDays.clamp(0, totalDays) / totalDays);
    final onTrack = goal.progress >= expected;
    if (onTrack) {
      return GoalScheduleStatus.onTrack;
    }
    final daysUntilDue = _calendarDate(dueDate).difference(today).inDays;
    // A deadline that has already passed is not "at risk" any more: the
    // goal missed it, so it is off track.
    if (daysUntilDue < 0) return GoalScheduleStatus.offTrack;
    return daysUntilDue <= 7
        ? GoalScheduleStatus.atRisk
        : GoalScheduleStatus.offTrack;
  }

  DateTime _calendarDate(DateTime value) {
    return DateTime.utc(value.year, value.month, value.day);
  }
}

/// The single rule behind every "average progress" number: active goals
/// that do not need review, without habits that have nothing due yet.
List<Goal> goalsForAverage(List<Goal> goals) => goals
    .where(
      (g) =>
          !g.needsReview &&
          g.status == GoalStatus.active &&
          !g.showsAdherenceDash,
    )
    .toList();
