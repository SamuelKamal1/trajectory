import 'package:trajectory/features/Goals/domain/domain.dart';

enum DailyActionStatusState { initial, loading, loaded, failure }

class DailyActionState {
  const DailyActionState({
    this.status = DailyActionStatusState.initial,
    this.actions = const [],
    this.errorMessage,
    this.startDate,
    this.endDate,
    this.hasOlderOverdue = false,
    this.infeasibleGoalIds = const {},
    this.shortfalls = const {},
    this.scheduleConflicts = const [],
  });

  final DailyActionStatusState status;
  final List<DailyAction> actions;
  final String? errorMessage;
  final DateTime? startDate;
  final DateTime? endDate;

  /// Whether older overdue actions exist beyond the loaded window.
  final bool hasOlderOverdue;
  final Set<String> infeasibleGoalIds;

  /// Goals whose remaining work does not fit their deadline and daily limit,
  /// with the fixes that would make them fit.
  final Map<String, PlanShortfall> shortfalls;

  /// Infeasible goals with no offered fix (habits with no eligible day).
  Set<String> get unfixableGoalIds =>
      infeasibleGoalIds.difference(shortfalls.keys.toSet());

  /// Work the priority budget pass could not place before its deadline.
  final List<ScheduleConflict> scheduleConflicts;

  bool get isLoading => status == DailyActionStatusState.loading;
  int get completedCount => actions
      .where((action) => action.status == DailyActionStatus.completed)
      .length;

  DailyActionState copyWith({
    DailyActionStatusState? status,
    List<DailyAction>? actions,
    String? errorMessage,
    DateTime? startDate,
    DateTime? endDate,
    bool? hasOlderOverdue,
    Set<String>? infeasibleGoalIds,
    Map<String, PlanShortfall>? shortfalls,
    List<ScheduleConflict>? scheduleConflicts,
    bool clearError = false,
  }) {
    return DailyActionState(
      status: status ?? this.status,
      actions: actions ?? this.actions,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      hasOlderOverdue: hasOlderOverdue ?? this.hasOlderOverdue,
      infeasibleGoalIds: infeasibleGoalIds ?? this.infeasibleGoalIds,
      shortfalls: shortfalls ?? this.shortfalls,
      scheduleConflicts: scheduleConflicts ?? this.scheduleConflicts,
    );
  }
}
