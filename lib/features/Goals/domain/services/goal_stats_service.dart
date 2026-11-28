import '../models/daily_action.dart';
import '../models/daily_action_status.dart';
import '../models/goal_stats.dart';

/// Computes the pace, forecast, and day statistics shown on goal details.
///
/// Pure and deterministic: dates are UTC calendar dates and "today" is
/// injected, so the results are fully testable.
class GoalStatsService {
  const GoalStatsService();

  GoalStats compute({
    required double targetAmount,
    required double currentAmount,
    required DateTime startDate,
    required DateTime endDate,
    required List<DailyAction> actions,
    required DateTime today,
    List<int> availableWeekdays = const [],
  }) {
    final todayDate = _calendarDate(today);
    final end = _calendarDate(endDate);
    final start = _calendarDate(startDate);

    final remaining = (targetAmount - currentAmount).clamp(0, double.infinity);
    final paceStart = start.isAfter(todayDate) ? start : todayDate;
    var daysLeft = 0;
    for (
      var day = paceStart;
      !day.isAfter(end);
      day = day.add(const Duration(days: 1))
    ) {
      if (availableWeekdays.isEmpty ||
          availableWeekdays.contains(day.weekday)) {
        daysLeft++;
      }
    }
    final requiredDailyPace = daysLeft == 0
        ? (remaining > 0 ? remaining : 0).toDouble()
        : remaining / daysLeft;

    // A day is completed only when something was done and nothing is left
    // pending: no planned or missed action, and no past action that was
    // replanned. Skipped rows and work moved off today do not block it. A day
    // counts as missed only when it is not completed.
    final byDay = <String, List<DailyAction>>{};
    for (final action in actions) {
      byDay
          .putIfAbsent(action.actionDate.toIso8601String(), () => [])
          .add(action);
    }
    var completedDays = 0;
    var missedDays = 0;
    for (final dayActions in byDay.values) {
      final hasCompleted = dayActions.any(
        (a) => a.status == DailyActionStatus.completed,
      );
      final hasUnfinished = dayActions.any(
        (a) =>
            a.status == DailyActionStatus.planned ||
            _isMissed(a, todayDate),
      );
      if (hasCompleted && !hasUnfinished) {
        completedDays++;
      } else if (dayActions.any((a) => _isMissed(a, todayDate))) {
        missedDays++;
      }
    }

    DateTime? forecast;
    if (remaining <= 0) {
      forecast = todayDate;
    } else if (currentAmount > 0 && !todayDate.isBefore(start)) {
      final elapsedDays = todayDate.difference(start).inDays + 1;
      final averageRate = currentAmount / elapsedDays;
      if (averageRate > 0) {
        final daysNeeded = (remaining / averageRate).ceil();
        forecast = todayDate.add(Duration(days: daysNeeded));
      }
    }

    return GoalStats(
      requiredDailyPace: requiredDailyPace,
      daysLeft: daysLeft,
      completedDays: completedDays,
      missedDays: missedDays,
      forecastedCompletion: forecast,
    );
  }

  DateTime _calendarDate(DateTime value) {
    return DateTime.utc(value.year, value.month, value.day);
  }
}

/// One bar of the recent-activity chart on the goal details screen.
class DayActivity {
  const DayActivity({
    required this.date,
    required this.planned,
    required this.completed,
    required this.hasMissed,
    required this.isFuture,
  });

  final DateTime date;

  /// Total planned amount across the day's actions.
  final double planned;

  /// Total completed amount across the day's actions.
  final double completed;

  /// Whether any action that day ended up missed.
  final bool hasMissed;

  /// Days after [today] have no outcome yet.
  final bool isFuture;
}

/// Groups [actions] into one [DayActivity] per calendar day for the [days]
/// days ending at [today] (inclusive), oldest first.
List<DayActivity> bucketActivity(
  List<DailyAction> actions,
  DateTime today,
  int days,
) {
  DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);
  final end = dayOnly(today);
  final todayUtc = DateTime.utc(today.year, today.month, today.day);
  final start = end.subtract(Duration(days: days - 1));
  final byDay = <DateTime, List<DailyAction>>{};
  for (final action in actions) {
    final day = dayOnly(action.actionDate);
    if (day.isBefore(start) || day.isAfter(end)) {
      continue;
    }
    byDay.putIfAbsent(day, () => []).add(action);
  }
  return [
    for (var i = 0; i < days; i++)
      () {
        final day = start.add(Duration(days: i));
        final dayActions = byDay[day] ?? const <DailyAction>[];
        return DayActivity(
          date: day,
          planned: dayActions.fold(0.0, (sum, a) => sum + a.plannedValue),
          completed: dayActions.fold(
            0.0,
            (sum, a) =>
                sum +
                (a.status == DailyActionStatus.completed
                    ? a.completedValue
                    : 0.0),
          ),
          hasMissed: dayActions.any((a) => _isMissed(a, todayUtc)),
          isFuture: day.isAfter(end),
        );
      }(),
  ];
}

/// A day counts as missed when its action was left undone (missed), or was
/// replanned on a day that has already passed. A rescheduled row dated today
/// or later is only work moved by the planner, not a missed day.
bool _isMissed(DailyAction action, DateTime todayUtc) =>
    action.status == DailyActionStatus.missed ||
    (action.status == DailyActionStatus.rescheduled &&
        action.actionDate.isBefore(todayUtc));
