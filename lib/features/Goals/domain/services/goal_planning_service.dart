import '../../data/models/goal_period.dart';
import '../models/daily_action.dart';
import '../models/goal_planning_input.dart';
import '../models/goal_planning_result.dart';

class GoalPlanningService {
  static const int _storagePrecision = 100;

  GoalPlanningResult plan(GoalPlanningInput input) {
    final days = _inclusiveDates(input.startDate, input.endDate)
        .where(
          (d) =>
              input.availableWeekdays.isEmpty ||
              input.availableWeekdays.contains(d.weekday),
        )
        .toList();
    if (days.isEmpty) throw StateError('planInfeasible');
    final remainingCents = _toStorageUnits(input.remainingAmount);
    if (remainingCents == 0) {
      return GoalPlanningResult(
        completedAmount: input.currentAmount,
        remainingAmount: 0,
        actions: const [],
      );
    }

    final integral = remainingCents % 100 == 0;
    final scale = integral && (input.dailyCap == null || input.dailyCap! >= 1)
        ? 100
        : 1;
    final units = remainingCents ~/ scale;
    final baseCents = units ~/ days.length;
    final remainder = units % days.length;
    final cap = input.dailyCap;
    if (cap != null &&
        (cap <= 0 ||
            !cap.isFinite ||
            ((cap * 100).floor() ~/ scale) * scale * days.length <
                remainingCents)) {
      throw StateError('planInfeasible');
    }
    final actions = <DailyAction>[];
    for (var index = 0; index < days.length; index++) {
      final amountInCents = (baseCents + (index < remainder ? 1 : 0)) * scale;
      if (amountInCents == 0) continue;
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
    List<int> availableWeekdays = const [],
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
    if (frequency > 100 || end.difference(start).inDays > 3660) {
      throw ArgumentError(
        'Use at most 100 occurrences per period and a ten-year planning range.',
      );
    }
    final dates = _recurringDates(
      start,
      end,
      frequency,
      period,
      availableWeekdays,
    );
    final plannedValue = (durationMinutes ?? 1).toDouble();
    final unit = durationMinutes == null ? 'session' : 'minutes';
    final slots = <DateTime, int>{};
    final actions = dates.map((date) {
      final slot = slots.update(date, (v) => v + 1, ifAbsent: () => 0);
      return DailyAction(
        id: '${_actionId(goalId, date)}-$slot',
        goalId: goalId,
        actionDate: date,
        plannedValue: plannedValue,
        unit: unit,
      );
    }).toList();
    return GoalPlanningResult(
      completedAmount: 0,
      remainingAmount: dates.length * plannedValue,
      actions: List.unmodifiable(actions),
    );
  }

  List<DateTime> _inclusiveDates(DateTime startDate, DateTime endDate) {
    if (endDate.difference(startDate).inDays > 3660) {
      throw ArgumentError('Use a planning range of ten years or less.');
    }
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
    List<int> availableWeekdays,
  ) {
    if (period == GoalPeriod.daily) {
      return [
        for (
          var day = start;
          !day.isAfter(end);
          day = day.add(const Duration(days: 1))
        )
          if (availableWeekdays.isEmpty ||
              availableWeekdays.contains(day.weekday))
            for (var i = 0; i < frequency; i++) day,
      ];
    }
    final dates = <DateTime>[];
    var periodStart = start;
    while (!periodStart.isAfter(end)) {
      final fullPeriodEnd = period == GoalPeriod.weekly
          ? periodStart.add(const Duration(days: 6))
          : DateTime.utc(periodStart.year, periodStart.month + 1, 0);
      final periodEnd = fullPeriodEnd.isAfter(end) ? end : fullPeriodEnd;
      final eligible = _inclusiveDates(periodStart, periodEnd)
          .where(
            (d) =>
                availableWeekdays.isEmpty ||
                availableWeekdays.contains(d.weekday),
          )
          .toList();
      if (eligible.isEmpty) throw StateError('planInfeasible');
      final daysInPeriod = eligible.length;
      for (var occurrence = 0; occurrence < frequency; occurrence++) {
        final offset = ((occurrence + .5) * daysInPeriod / frequency).floor();
        final date = eligible[offset];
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
