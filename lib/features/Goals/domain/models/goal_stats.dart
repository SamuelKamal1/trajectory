/// Planning statistics shown on the goal details screen.
class GoalStats {
  const GoalStats({
    required this.requiredDailyPace,
    required this.daysLeft,
    required this.completedDays,
    required this.missedDays,
    this.forecastedCompletion,
  });

  /// Amount the user must complete per remaining day (inclusive of today) to
  /// finish by the deadline. Zero when nothing remains.
  final double requiredDailyPace;

  /// Inclusive days from today to the deadline; zero when it has passed.
  final int daysLeft;

  /// Scheduled days with at least one completed action.
  final int completedDays;

  /// Days whose actions were marked missed.
  final int missedDays;

  /// Estimated completion date from the average completion rate so far.
  /// Null when there is not enough completion history to forecast.
  final DateTime? forecastedCompletion;
}
