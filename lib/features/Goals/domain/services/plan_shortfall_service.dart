import '../models/daily_action.dart';
import '../models/goal_planning_input.dart';
import '../models/plan_shortfall.dart';

/// A plan that fills each eligible day up to the daily limit and reports
/// what is left over, instead of refusing to plan at all.
class PartialPlan {
  const PartialPlan({required this.actions, required this.shortfall});
  final List<DailyAction> actions;
  final PlanShortfall shortfall;
}

class PlanShortfallService {
  static const int _precision = 100;
  static const int _maxExtensionDays = 366;

  /// Returns null when [input] fits (no daily limit, or the limit is enough).
  PartialPlan? plan(GoalPlanningInput input) {
    final days = _eligibleDays(input, input.startDate, input.endDate);
    final remaining = _cents(input.remainingAmount);
    if (remaining <= 0) return null;
    final perDay = _perDayCents(input.dailyCap, remaining);
    if (days.isNotEmpty &&
        (perDay == null || perDay * days.length >= remaining)) {
      return null;
    }

    var left = remaining;
    final actions = <DailyAction>[];
    if (perDay != null && perDay > 0) {
      for (final day in days) {
        if (left <= 0) break;
        final amount = left < perDay ? left : perDay;
        left -= amount;
        actions.add(
          DailyAction(
            id: _actionId(input.goalId, day),
            goalId: input.goalId,
            actionDate: day,
            plannedValue: amount / _precision,
            unit: input.unit,
          ),
        );
      }
    }
    return PartialPlan(
      actions: List.unmodifiable(actions),
      shortfall: PlanShortfall(
        goalId: input.goalId,
        unplacedAmount: left / _precision,
        dailyCap: input.dailyCap,
        suggestedDeadline: _suggestedDeadline(input, remaining, perDay),
        suggestedDailyCap: _suggestedCap(input, remaining, days.length),
      ),
    );
  }

  DateTime? _suggestedDeadline(
    GoalPlanningInput input,
    int remaining,
    int? perDay,
  ) {
    if (perDay == null || perDay <= 0) return null;
    var count = _eligibleDays(input, input.startDate, input.endDate).length;
    var day = input.endDate;
    for (var i = 0; i < _maxExtensionDays; i++) {
      day = day.add(const Duration(days: 1));
      if (_isEligible(input, day)) count++;
      if (count > 0 && perDay * count >= remaining) return day;
    }
    return null;
  }

  double? _suggestedCap(GoalPlanningInput input, int remaining, int days) {
    if (days == 0) return null;
    final integral = remaining % _precision == 0;
    if (integral) {
      return ((remaining ~/ _precision) / days).ceilToDouble();
    }
    return (remaining / days).ceil() / _precision;
  }

  /// Whole units when the work is countable and the limit is one or more,
  /// matching how [GoalPlanningService] splits a daily amount.
  int? _perDayCents(double? cap, int remaining) {
    if (cap == null) return null;
    if (!cap.isFinite || cap <= 0) return 0;
    final integral = remaining % _precision == 0;
    if (integral && cap >= 1) return cap.floor() * _precision;
    return (cap * _precision).floor();
  }

  List<DateTime> _eligibleDays(
    GoalPlanningInput input,
    DateTime start,
    DateTime end,
  ) {
    final days = <DateTime>[];
    for (
      var day = start;
      !day.isAfter(end);
      day = day.add(const Duration(days: 1))
    ) {
      if (_isEligible(input, day)) days.add(day);
    }
    return days;
  }

  bool _isEligible(GoalPlanningInput input, DateTime day) =>
      input.availableWeekdays.isEmpty ||
      input.availableWeekdays.contains(day.weekday);

  int _cents(double value) => (value * _precision).round();

  String _actionId(String goalId, DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$goalId-${date.year}-$month-$day';
  }
}
