import '../../data/models/goal.dart';
import '../../data/models/goal_type.dart';

/// Where a habit's sessions are planned up to.
///
/// A habit with no end date cannot be planned forever, so its sessions live
/// in a rolling window: every load plans from today up to [windowDays] ahead.
/// The window is longer than any realistic gap between app opens, so the
/// daily list, the calendar and the reminder service still find today's
/// sessions after a long break, while the stored rows stay small (about one
/// row per session, so under two hundred rows for a twice-daily habit).
class RecurringHorizon {
  const RecurringHorizon({this.windowDays = defaultWindowDays});

  static const int defaultWindowDays = 90;

  final int windowDays;

  /// True when [goal] is a habit with no end date: it keeps going until the
  /// user stops it or gives it an end date.
  static bool isOngoing(Goal goal) =>
      goal.type == GoalType.recurring && goal.endDate == null;

  /// Last calendar day [goal] should have sessions planned for.
  DateTime planningEnd(Goal goal, DateTime today) {
    final end = goal.endDate;
    if (end != null) return calendarDate(end);
    final start = calendarDate(goal.startDate);
    final day = calendarDate(today);
    final base = start.isAfter(day) ? start : day;
    return base.add(Duration(days: windowDays));
  }

  /// First calendar day of a rolling window: never before today, so a long
  /// break between app opens does not create months of missed sessions.
  DateTime rollingStart(Goal goal, DateTime today) {
    final start = calendarDate(goal.startDate);
    final day = calendarDate(today);
    return start.isAfter(day) ? start : day;
  }

  DateTime calendarDate(DateTime value) =>
      DateTime.utc(value.year, value.month, value.day);
}
