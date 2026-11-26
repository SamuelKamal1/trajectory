import 'daily_action_status.dart';

class DailyAction {
  DailyAction({
    required this.id,
    required this.goalId,
    required DateTime actionDate,
    required this.plannedValue,
    required this.unit,
    this.completedValue = 0,
    this.progressCredit,
    this.status = DailyActionStatus.planned,
    this.completedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : actionDate = _calendarDate(actionDate),
       createdAt = (createdAt ?? DateTime.now()).toUtc(),
       updatedAt = (updatedAt ?? DateTime.now()).toUtc() {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'Action id cannot be empty');
    }
    if (goalId.trim().isEmpty) {
      throw ArgumentError.value(goalId, 'goalId', 'Goal id cannot be empty');
    }
    if (!plannedValue.isFinite || plannedValue < 0) {
      throw ArgumentError.value(
        plannedValue,
        'plannedValue',
        'Planned value must be finite and non-negative',
      );
    }
    if (!completedValue.isFinite ||
        completedValue < 0 ||
        completedValue > plannedValue) {
      throw ArgumentError.value(
        completedValue,
        'completedValue',
        'Completed value must be between zero and planned value',
      );
    }
    if (progressCredit != null &&
        (!progressCredit!.isFinite ||
            progressCredit! < 0 ||
            progressCredit! > completedValue)) {
      throw ArgumentError('Invalid task progress credit');
    }
    if (unit.trim().isEmpty) {
      throw ArgumentError.value(unit, 'unit', 'Unit cannot be empty');
    }
  }

  final String id;
  final String goalId;
  final DateTime actionDate;
  final double plannedValue;
  final double completedValue;
  final double? progressCredit;
  final String unit;
  final DailyActionStatus status;
  final DateTime? completedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  DailyAction complete({DateTime? completedAt}) {
    return DailyAction(
      id: id,
      goalId: goalId,
      actionDate: actionDate,
      plannedValue: plannedValue,
      completedValue: plannedValue,
      unit: unit,
      status: DailyActionStatus.completed,
      completedAt: completedAt ?? DateTime.now().toUtc(),
      createdAt: createdAt,
      updatedAt: DateTime.now().toUtc(),
    );
  }

  DailyAction undo() {
    return DailyAction(
      id: id,
      goalId: goalId,
      actionDate: actionDate,
      plannedValue: plannedValue,
      unit: unit,
      createdAt: createdAt,
      updatedAt: DateTime.now().toUtc(),
    );
  }

  DailyAction skip() {
    return DailyAction(
      id: id,
      goalId: goalId,
      actionDate: actionDate,
      plannedValue: plannedValue,
      unit: unit,
      status: DailyActionStatus.skipped,
      completedValue: 0,
      createdAt: createdAt,
      updatedAt: DateTime.now().toUtc(),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'goal_id': goalId,
      'action_date': actionDate.toIso8601String(),
      'planned_value': plannedValue,
      'completed_value': completedValue,
      'progress_credit': progressCredit,
      'unit': unit,
      'status': status.value,
      'completed_at': completedAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory DailyAction.fromMap(Map<String, Object?> map) {
    return DailyAction(
      id: map['id']! as String,
      goalId: map['goal_id']! as String,
      actionDate: DateTime.parse(map['action_date']! as String),
      plannedValue: (map['planned_value']! as num).toDouble(),
      completedValue: (map['completed_value'] as num?)?.toDouble() ?? 0,
      progressCredit: (map['progress_credit'] as num?)?.toDouble(),
      unit: map['unit']! as String,
      status: _statusFromValue(map['status']! as String),
      completedAt: _parseDate(map['completed_at']),
      createdAt: DateTime.parse(map['created_at']! as String),
      updatedAt: DateTime.parse(map['updated_at']! as String),
    );
  }

  static DateTime _calendarDate(DateTime value) {
    return DateTime.utc(value.year, value.month, value.day);
  }

  static DateTime? _parseDate(Object? value) {
    return value == null ? null : DateTime.parse(value as String);
  }

  static DailyActionStatus _statusFromValue(String value) {
    return DailyActionStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => throw ArgumentError('Unknown action status: $value'),
    );
  }
}
