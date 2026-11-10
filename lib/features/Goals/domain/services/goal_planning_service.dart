import '../models/daily_action.dart';
import '../models/goal_planning_input.dart';
import '../models/goal_planning_result.dart';

class GoalPlanningService {
  static const int _storagePrecision = 100;

  GoalPlanningResult plan(GoalPlanningInput input) {
    final days = _inclusiveDates(input.startDate, input.endDate);
    final remainingCents = _toStorageUnits(input.remainingAmount);
    if (remainingCents == 0) {
      return GoalPlanningResult(
        completedAmount: input.currentAmount,
        remainingAmount: 0,
        actions: const [],
      );
    }

    final baseCents = remainingCents ~/ days.length;
    final remainder = remainingCents % days.length;
    final actions = <DailyAction>[];

    for (var index = 0; index < days.length; index++) {
      final amountInCents = baseCents + (index < remainder ? 1 : 0);
      actions.add(
        DailyAction(
          id: _actionId(input.goalId, days[index]),
          goalId: input.goalId,
          actionDate: days[index],
          plannedValue: amountInCents / _storagePrecision,
          unit: input.unit,
        ),
      );
    }

    return GoalPlanningResult(
      completedAmount: input.currentAmount,
      remainingAmount: remainingCents / _storagePrecision,
      actions: List.unmodifiable(actions),
    );
  }

  List<DateTime> _inclusiveDates(DateTime startDate, DateTime endDate) {
    final dates = <DateTime>[];
    var date = startDate;
    while (!date.isAfter(endDate)) {
      dates.add(date);
      date = date.add(const Duration(days: 1));
    }
    return dates;
  }

  int _toStorageUnits(double value) {
    return (value * _storagePrecision).round();
  }

  String _actionId(String goalId, DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$goalId-${date.year}-$month-$day';
  }
}
