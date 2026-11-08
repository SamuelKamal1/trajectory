enum GoalType {
  quantitative('quantity'),
  recurring('habit');

  const GoalType(this.value);

  final String value;

  static GoalType fromValue(String value) {
    return GoalType.values.firstWhere(
      (type) => type.value == value,
      orElse: () => throw ArgumentError('Unknown goal type: $value'),
    );
  }
}
