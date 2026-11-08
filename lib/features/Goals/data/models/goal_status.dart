enum GoalStatus {
  active('active'),
  completed('completed'),
  paused('paused'),
  archived('archived');

  const GoalStatus(this.value);

  final String value;

  static GoalStatus fromValue(String value) {
    return GoalStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => throw ArgumentError('Unknown goal status: $value'),
    );
  }
}
