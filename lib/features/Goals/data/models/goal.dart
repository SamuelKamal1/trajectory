import 'goal_period.dart';
import 'goal_status.dart';
import 'goal_type.dart';

class Goal {
  Goal({
    required this.id,
    required this.title,
    required this.type,
    required DateTime startDate,
    DateTime? deadline,
    DateTime? endDate,
    this.description,
    this.category,
    this.targetValue,
    this.currentValue = 0,
    this.unit,
    this.frequency,
    this.period,
    this.durationMinutes,
    this.status = GoalStatus.active,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : deadline = deadline?.toUtc(),
       endDate = endDate?.toUtc(),
       startDate = startDate.toUtc(),
       createdAt = (createdAt ?? DateTime.now()).toUtc(),
       updatedAt = (updatedAt ?? DateTime.now()).toUtc() {
    final target = targetValue;
    final frequencyValue = frequency;
    final duration = durationMinutes;

    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'Goal id cannot be empty');
    }
    if (title.trim().isEmpty) {
      throw ArgumentError.value(title, 'title', 'Goal title cannot be empty');
    }
    if (currentValue < 0) {
      throw ArgumentError.value(
        currentValue,
        'currentValue',
        'Current value cannot be negative',
      );
    }
    if (target != null && currentValue > target) {
      throw ArgumentError.value(
        currentValue,
        'currentValue',
        'Current value cannot exceed the target value',
      );
    }
    if (type == GoalType.quantitative &&
        (targetValue == null || targetValue! <= 0)) {
      throw ArgumentError(
        'Quantitative goals require a target value greater than zero',
      );
    }
    if (type == GoalType.recurring &&
        (frequency == null || frequency! <= 0 || period == null)) {
      throw ArgumentError(
        'Recurring goals require a positive frequency and a period',
      );
    }
    if (type == GoalType.recurring && endDate == null) {
      throw ArgumentError('Recurring goals require an end date');
    }
    if (target != null && target < 0) {
      throw ArgumentError.value(
        target,
        'targetValue',
        'Target value cannot be negative',
      );
    }
    if (frequencyValue != null && frequencyValue <= 0) {
      throw ArgumentError.value(
        frequencyValue,
        'frequency',
        'Frequency must be greater than zero',
      );
    }
    if (duration != null && duration <= 0) {
      throw ArgumentError.value(
        duration,
        'durationMinutes',
        'Duration must be greater than zero',
      );
    }
    if (deadline != null && deadline.isBefore(startDate)) {
      throw ArgumentError('Deadline cannot be before the start date');
    }
    if (endDate != null && endDate.isBefore(startDate)) {
      throw ArgumentError('End date cannot be before the start date');
    }
  }

  final String id;
  final String title;
  final String? description;
  final GoalType type;
  final String? category;
  final DateTime startDate;
  final DateTime? deadline;
  final DateTime? endDate;
  final double? targetValue;
  final double currentValue;
  final String? unit;
  final int? frequency;
  final GoalPeriod? period;
  final int? durationMinutes;
  final GoalStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isCompleted {
    return status == GoalStatus.completed;
  }

  double get progress {
    final target = targetValue;
    if (target == null || target == 0) {
      return 0;
    }
    return (currentValue / target).clamp(0, 1).toDouble();
  }

  Goal copyWith({
    String? id,
    String? title,
    String? description,
    GoalType? type,
    String? category,
    DateTime? startDate,
    DateTime? deadline,
    DateTime? endDate,
    double? targetValue,
    double? currentValue,
    String? unit,
    int? frequency,
    GoalPeriod? period,
    int? durationMinutes,
    GoalStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Goal(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      type: type ?? this.type,
      category: category ?? this.category,
      startDate: startDate ?? this.startDate,
      deadline: deadline ?? this.deadline,
      endDate: endDate ?? this.endDate,
      targetValue: targetValue ?? this.targetValue,
      currentValue: currentValue ?? this.currentValue,
      unit: unit ?? this.unit,
      frequency: frequency ?? this.frequency,
      period: period ?? this.period,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'type': type.value,
      'category': category,
      'start_date': startDate.toIso8601String(),
      'deadline': deadline?.toIso8601String(),
      'end_date': endDate?.toIso8601String(),
      'target_value': targetValue,
      'current_value': currentValue,
      'unit': unit,
      'frequency': frequency,
      'period': period?.value,
      'duration_minutes': durationMinutes,
      'status': status.value,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory Goal.fromMap(Map<String, Object?> map) {
    return Goal(
      id: map['id']! as String,
      title: map['title']! as String,
      description: map['description'] as String?,
      type: GoalType.fromValue(map['type']! as String),
      category: map['category'] as String?,
      startDate: DateTime.parse(map['start_date']! as String),
      deadline: _parseDate(map['deadline']),
      endDate: _parseDate(map['end_date']),
      targetValue: (map['target_value'] as num?)?.toDouble(),
      currentValue: (map['current_value'] as num?)?.toDouble() ?? 0,
      unit: map['unit'] as String?,
      frequency: (map['frequency'] as num?)?.toInt(),
      period: _parsePeriod(map['period']),
      durationMinutes: map['duration_minutes'] as int?,
      status: GoalStatus.fromValue(map['status']! as String),
      createdAt: DateTime.parse(map['created_at']! as String),
      updatedAt: DateTime.parse(map['updated_at']! as String),
    );
  }
}

DateTime? _parseDate(Object? value) {
  return value == null ? null : DateTime.parse(value as String);
}

GoalPeriod? _parsePeriod(Object? value) {
  return value == null ? null : GoalPeriod.fromValue(value as String);
}
