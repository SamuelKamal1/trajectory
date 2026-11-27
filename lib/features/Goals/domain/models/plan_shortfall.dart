/// Work that cannot be placed before a goal's deadline within its daily
/// limit, plus the smallest changes that would make the goal fit again.
class PlanShortfall {
  const PlanShortfall({
    required this.goalId,
    required this.unplacedAmount,
    this.dailyCap,
    this.suggestedDeadline,
    this.suggestedDailyCap,
  });

  final String goalId;

  /// Amount left over after every eligible day is filled up to the limit.
  final double unplacedAmount;
  final double? dailyCap;

  /// Earliest later deadline that fits, null when none within a year does.
  final DateTime? suggestedDeadline;

  /// Smallest daily limit that fits the current deadline.
  final double? suggestedDailyCap;
}
