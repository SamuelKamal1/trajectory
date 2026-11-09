enum GoalStatus {
  active('active'),
  completed('completed'),
  paused('paused'),
  archived('archived');

  const GoalStatus(this.value);

  final String value;

  String get label => '${value[0].toUpperCase()}${value.substring(1)}';

  static GoalStatus fromValue(String value) {
    final normalizedValue = value.trim().toLowerCase();
    return GoalStatus.values.firstWhere(
      (status) => status.value == normalizedValue,
      orElse: () => throw ArgumentError('Unknown goal status: $value'),
    );
  }
}
