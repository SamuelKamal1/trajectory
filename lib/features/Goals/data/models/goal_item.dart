class GoalItem {
  GoalItem({
    required this.id,
    required this.goalId,
    required this.title,
    required this.targetValue,
    this.currentValue = 0,
    this.unit,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : createdAt = (createdAt ?? DateTime.now()).toUtc(),
       updatedAt = (updatedAt ?? DateTime.now()).toUtc() {
    if (id.trim().isEmpty || goalId.trim().isEmpty) {
      throw ArgumentError('Goal item and goal ids cannot be empty');
    }
    if (title.trim().isEmpty) {
      throw ArgumentError.value(title, 'title', 'Item title cannot be empty');
    }
    if (targetValue <= 0) {
      throw ArgumentError.value(
        targetValue,
        'targetValue',
        'Target value must be greater than zero',
      );
    }
    if (currentValue < 0) {
      throw ArgumentError.value(
        currentValue,
        'currentValue',
        'Current value cannot be negative',
      );
    }
  }

  final String id;
  final String goalId;
  final String title;
  final double targetValue;
  final double currentValue;
  final String? unit;
  final DateTime createdAt;
  final DateTime updatedAt;

  double get progress => (currentValue / targetValue).clamp(0, 1).toDouble();

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'goal_id': goalId,
      'title': title,
      'target_value': targetValue,
      'current_value': currentValue,
      'unit': unit,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory GoalItem.fromMap(Map<String, Object?> map) {
    return GoalItem(
      id: map['id']! as String,
      goalId: map['goal_id']! as String,
      title: map['title']! as String,
      targetValue: (map['target_value']! as num).toDouble(),
      currentValue: (map['current_value'] as num?)?.toDouble() ?? 0,
      unit: map['unit'] as String?,
      createdAt: DateTime.parse(map['created_at']! as String),
      updatedAt: DateTime.parse(map['updated_at']! as String),
    );
  }
}
