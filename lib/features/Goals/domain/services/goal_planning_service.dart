import '../../data/models/goal_period.dart';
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

  GoalPlanningResult planRecurring({
    required String goalId,
    required DateTime startDate,
    required DateTime endDate,
    required int frequency,
    required GoalPeriod period,
    int? durationMinutes,
  }) {
    if (goalId.trim().isEmpty) {
      throw ArgumentError.value(goalId, 'goalId', 'Goal id cannot be empty');
    }
    if (frequency <= 0) {
      throw ArgumentError.value(
        frequency,
        'frequency',
        'Frequency must be greater than zero',
      );
    }
    final start = _calendarDate(startDate);
    final end = _calendarDate(endDate);
    if (end.isBefore(start)) {
      throw ArgumentError('End date cannot be before the start date');
    }
    final dates = _recurringDates(start, end, frequency, period);
    final plannedValue = (durationMinutes ?? 1).toDouble();
    final unit = durationMinutes == null ? 'session' : 'minutes';
    return GoalPlanningResult(
      completedAmount: 0,
      remainingAmount: dates.length * plannedValue,
      actions: List.unmodifiable(
        dates.map(
          (date) => DailyAction(
            id: _actionId(goalId, date),
            goalId: goalId,
            actionDate: date,
            plannedValue: plannedValue,
            unit: unit,
          ),
        ),
      ),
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

  List<DateTime> _recurringDates(
    DateTime start,
    DateTime end,
    int frequency,
    GoalPeriod period,
  ) {
    if (period == GoalPeriod.daily) {
      return _datesEveryDays(start, end, frequency);
    }
    final dates = <DateTime>[];
    var periodStart = start;
    while (!periodStart.isAfter(end)) {
      final periodEnd = period == GoalPeriod.weekly
          ? periodStart.add(const Duration(days: 6))
          : DateTime.utc(periodStart.year, periodStart.month + 1, 0);
      final daysInPeriod = periodEnd.difference(periodStart).inDays + 1;
      for (var occurrence = 0; occurrence < frequency; occurrence++) {
        final offset = ((occurrence + 1) * daysInPeriod / (frequency + 1))
            .floor();
        final date = periodStart.add(
          Duration(days: offset > 0 ? offset - 1 : 0),
        );
        if (!date.isBefore(start) && !date.isAfter(end)) {
          dates.add(date);
        }
      }
      periodStart = period == GoalPeriod.weekly
          ? periodStart.add(const Duration(days: 7))
          : DateTime.utc(periodStart.year, periodStart.month + 1, 1);
    }
    return dates;
  }

  List<DateTime> _datesEveryDays(DateTime start, DateTime end, int interval) {
    final dates = <DateTime>[];
    var date = start;
    while (!date.isAfter(end)) {
      dates.add(date);
      date = date.add(Duration(days: interval));
    }
    return dates;
  }

  DateTime _calendarDate(DateTime value) {
    return DateTime.utc(value.year, value.month, value.day);
  }

  int _toStorageUnits(double value) => (value * _storagePrecision).round();

  String _actionId(String goalId, DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$goalId-${date.year}-$month-$day';
  }
}
