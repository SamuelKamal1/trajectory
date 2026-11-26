import '../../data/models/models.dart';
import '../models/daily_action.dart';
import '../models/daily_action_status.dart';
import '../models/goal_planning_input.dart';
import 'goal_planning_service.dart';

/// A preview and commit use the same calculation. No writes happen here.
class SkipPlan {
  const SkipPlan({
    required this.goal,
    required this.fromDate,
    required this.actions,
    required this.extendsDeadline,
  });
  final Goal goal;
  final DateTime fromDate;
  final List<DailyAction> actions;
  final bool extendsDeadline;
}

class SkipPlanningService {
  const SkipPlanningService();
  SkipPlan calculate({
    required Goal goal,
    required List<DailyAction> actions,
    required DailyAction changed,
    required DateTime today,
  }) {
    final day = DateTime.utc(today.year, today.month, today.day);
    var start = goal.startDate.isAfter(day)
        ? DateTime.utc(
            goal.startDate.year,
            goal.startDate.month,
            goal.startDate.day,
          )
        : day;
    final rows = actions.map((a) => a.id == changed.id ? changed : a).toList();
    final closedToday = rows.any(
      (a) =>
          a.actionDate == start &&
          (a.status == DailyActionStatus.completed ||
              a.status == DailyActionStatus.skipped),
    );
    var reserved = 0.0;
    if (closedToday) {
      reserved = rows
          .where(
            (a) =>
                a.actionDate == start &&
                (a.status == DailyActionStatus.planned ||
                    a.status == DailyActionStatus.missed),
          )
          .fold(0.0, (s, a) => s + a.plannedValue - a.completedValue);
      start = start.add(const Duration(days: 1));
    }
    final remaining = (goal.targetValue! - goal.currentValue - reserved)
        .clamp(0.0, double.infinity)
        .toDouble();
    final originalEnd = goal.deadline ?? goal.endDate!;
    var end = DateTime.utc(
      originalEnd.year,
      originalEnd.month,
      originalEnd.day,
    );
    if (remaining < .005) {
      return SkipPlan(
        goal: goal,
        fromDate: start,
        actions: const [],
        extendsDeadline: false,
      );
    }
    // Match the planner's whole-unit vs hundredth-unit capacity rounding.
    final cents = (remaining * 100).round();
    final scale =
        cents % 100 == 0 && (goal.dailyCap == null || goal.dailyCap! >= 1)
        ? 100
        : 1;
    final capacity = goal.dailyCap == null
        ? cents
        : ((goal.dailyCap! * 100).floor() ~/ scale) * scale;
    if (capacity <= 0) throw StateError('planInfeasible');
    final daysNeeded = (cents / capacity).ceil();
    var available = 0;
    DateTime? earliest;
    for (var offset = 0; offset <= 3660; offset++) {
      final d = start.add(Duration(days: offset));
      if (goal.availableWeekdays.isEmpty ||
          goal.availableWeekdays.contains(d.weekday)) {
        available++;
      }
      if (available >= daysNeeded) {
        earliest = d;
        break;
      }
    }
    if (earliest == null) throw StateError('planInfeasible');
    if (earliest.isAfter(end)) end = earliest;
    final extended = end.isAfter(
      DateTime.utc(originalEnd.year, originalEnd.month, originalEnd.day),
    );
    final updated = extended
        ? (goal.deadline != null
              ? goal.copyWith(deadline: end)
              : goal.copyWith(endDate: end))
        : goal;
    final plan = GoalPlanningService().plan(
      GoalPlanningInput(
        goalId: goal.id,
        startDate: start,
        endDate: end,
        targetAmount: goal.targetValue!,
        currentAmount: goal.targetValue! - remaining,
        unit: goal.unit!,
        availableWeekdays: goal.availableWeekdays,
        dailyCap: goal.dailyCap,
      ),
    );
    return SkipPlan(
      goal: updated,
      fromDate: start,
      actions: plan.actions,
      extendsDeadline: extended,
    );
  }
}
