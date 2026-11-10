import 'daily_action_status.dart';

class DailyAction {
  const DailyAction({
    required this.id,
    required this.goalId,
    required this.actionDate,
    required this.plannedValue,
    required this.unit,
    this.completedValue = 0,
    this.status = DailyActionStatus.planned,
    this.completedAt,
  });

  final String id;
  final String goalId;
  final DateTime actionDate;
  final double plannedValue;
  final double completedValue;
  final String unit;
  final DailyActionStatus status;
  final DateTime? completedAt;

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
    );
  }

  DailyAction undo() {
    return DailyAction(
      id: id,
      goalId: goalId,
      actionDate: actionDate,
      plannedValue: plannedValue,
      unit: unit,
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
    );
  }
}
