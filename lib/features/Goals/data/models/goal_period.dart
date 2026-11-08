enum GoalPeriod {
  daily('day'),
  weekly('week'),
  monthly('month');

  const GoalPeriod(this.value);

  final String value;

  static GoalPeriod fromValue(String value) {
    return GoalPeriod.values.firstWhere(
      (period) => period.value == value,
      orElse: () => throw ArgumentError('Unknown goal period: $value'),
    );
  }
}
