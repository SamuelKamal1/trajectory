import 'dart:convert';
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
    this.needsReview = false,
    this.adherenceRate,
    this.adherenceDueSessions,
    this.unit,
    this.frequency,
    this.period,
    this.durationMinutes,
    this.availableWeekdays = const [],
    this.dailyCap,
    this.minutesPerUnit,
    this.splitUnits = false,
    this.priority = 0,
    this.status = GoalStatus.active,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : deadline = deadline?.toUtc(),
       endDate = endDate?.toUtc(),
       startDate = startDate.toUtc(),
       createdAt = (createdAt ?? DateTime.now()).toUtc(),
       updatedAt = (updatedAt ?? DateTime.now()).toUtc() {
    if (availableWeekdays.any((d) => d < 1 || d > 7)) {
      throw ArgumentError('Invalid weekdays');
    }
    if (dailyCap != null && (!dailyCap!.isFinite || dailyCap! <= 0)) {
      throw ArgumentError('Invalid daily cap');
    }
    if (minutesPerUnit != null &&
        (!minutesPerUnit!.isFinite || minutesPerUnit! <= 0)) {
      throw ArgumentError('Invalid time estimate');
    }
    final target = targetValue;
    final frequencyValue = frequency;
    final duration = durationMinutes;

    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'Goal id cannot be empty');
    }
    if (title.trim().isEmpty) {
      throw ArgumentError.value(title, 'title', 'Goal title cannot be empty');
    }
    if (!currentValue.isFinite || currentValue < 0) {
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
    if (target != null && (!target.isFinite || target < 0)) {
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
  final bool needsReview;
  final double? adherenceRate;

  /// Scheduled sessions before today that [adherenceRate] is measured
  /// against. Null when the goal is not a habit or the count was never
  /// computed; zero means the habit has no past session yet.
  final int? adherenceDueSessions;
  final String? unit;
  final int? frequency;
  final GoalPeriod? period;
  final int? durationMinutes;
  final List<int> availableWeekdays;
  final double? dailyCap;
  final double? minutesPerUnit;

  /// When true every unit of the target is its own action (pages, videos).
  /// When false the day's share is a single block (km, minutes).
  final bool splitUnits;
  final int priority;
  final GoalStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isCompleted {
    return !needsReview && status == GoalStatus.completed;
  }

  /// True when a habit has no past session to be measured against yet, so
  /// its adherence is shown as a dash instead of a misleading 100%.
  bool get showsAdherenceDash =>
      type == GoalType.recurring && adherenceDueSessions == 0;

  double get progress {
    if (type == GoalType.recurring && adherenceRate != null && !needsReview) {
      return adherenceRate!;
    }
    final target = targetValue;
    if (needsReview || target == null || target == 0) {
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
    bool? needsReview,
    double? adherenceRate,
    int? adherenceDueSessions,
    bool clearTargetValue = false,
    String? unit,
    int? frequency,
    GoalPeriod? period,
    int? durationMinutes,
    List<int>? availableWeekdays,
    double? dailyCap,
    bool clearDailyCap = false,
    double? minutesPerUnit,
    bool clearMinutesPerUnit = false,
    bool? splitUnits,
    int? priority,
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
      targetValue: clearTargetValue ? null : targetValue ?? this.targetValue,
      currentValue: currentValue ?? this.currentValue,
      needsReview: needsReview ?? this.needsReview,
      adherenceRate: adherenceRate ?? this.adherenceRate,
      adherenceDueSessions: adherenceDueSessions ?? this.adherenceDueSessions,
      unit: unit ?? this.unit,
      frequency: frequency ?? this.frequency,
      period: period ?? this.period,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      availableWeekdays: availableWeekdays ?? this.availableWeekdays,
      dailyCap: clearDailyCap ? null : dailyCap ?? this.dailyCap,
      minutesPerUnit: clearMinutesPerUnit
          ? null
          : minutesPerUnit ?? this.minutesPerUnit,
      splitUnits: splitUnits ?? this.splitUnits,
      priority: priority ?? this.priority,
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
      'needs_review': needsReview ? 1 : 0,
      'unit': unit,
      'frequency': frequency,
      'period': period?.value,
      'duration_minutes': durationMinutes,
      'available_weekdays': jsonEncode(availableWeekdays),
      'daily_cap': dailyCap,
      'minutes_per_unit': minutesPerUnit,
      'split_units': splitUnits ? 1 : 0,
      'priority': priority,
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
      needsReview: map['needs_review'] == 1,
      unit: map['unit'] as String?,
      frequency: (map['frequency'] as num?)?.toInt(),
      period: _parsePeriod(map['period']),
      durationMinutes: map['duration_minutes'] as int?,
      availableWeekdays:
          (jsonDecode(map['available_weekdays'] as String? ?? '[]') as List)
              .cast<int>(),
      dailyCap: (map['daily_cap'] as num?)?.toDouble(),
      minutesPerUnit: (map['minutes_per_unit'] as num?)?.toDouble(),
      splitUnits: map['split_units'] == 1 || map['split_units'] == true,
      priority: (map['priority'] as num?)?.toInt() ?? 0,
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
