class GoalPlanningInput {
  GoalPlanningInput({
    required this.goalId,
    required DateTime startDate,
    required DateTime endDate,
    required this.targetAmount,
    required this.unit,
    this.currentAmount = 0,
    this.frequency = 1,
    this.availableWeekdays = const [],
    this.dailyCap,
  }) : startDate = _calendarDate(startDate),
       endDate = _calendarDate(endDate) {
    if (goalId.trim().isEmpty) {
      throw ArgumentError.value(goalId, 'goalId', 'Goal id cannot be empty');
    }
    if (unit.trim().isEmpty) {
      throw ArgumentError.value(unit, 'unit', 'Unit cannot be empty');
    }
    if (!targetAmount.isFinite || targetAmount <= 0) {
      throw ArgumentError.value(
        targetAmount,
        'targetAmount',
        'Target amount must be finite and greater than zero',
      );
    }
    if (!currentAmount.isFinite || currentAmount < 0) {
      throw ArgumentError.value(
        currentAmount,
        'currentAmount',
        'Current amount must be finite and non-negative',
      );
    }
    if (currentAmount > targetAmount) {
      throw ArgumentError.value(
        currentAmount,
        'currentAmount',
        'Current amount cannot exceed the target amount',
      );
    }
    if (frequency != 1) {
      throw ArgumentError.value(
        frequency,
        'frequency',
        'Only daily frequency 1 is supported',
      );
    }
    if (endDate.isBefore(startDate)) {
      throw ArgumentError('End date cannot be before the start date');
    }
  }

  final String goalId;
  final DateTime startDate;
  final DateTime endDate;
  final double targetAmount;
  final double currentAmount;
  final String unit;
  final int frequency;
  final List<int> availableWeekdays;
  final double? dailyCap;

  double get remainingAmount => targetAmount - currentAmount;

  static DateTime _calendarDate(DateTime value) {
    return DateTime.utc(value.year, value.month, value.day);
  }
}
