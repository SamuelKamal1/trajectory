import 'package:trajectory/features/Goals/data/models/models.dart';

class GoalFormState {
  const GoalFormState({
    this.type = GoalType.quantitative,
    this.period,
    this.startDate,
    this.deadline,
    this.endDate,
  });

  final GoalType type;
  final GoalPeriod? period;
  final DateTime? startDate;
  final DateTime? deadline;
  final DateTime? endDate;

  GoalFormState copyWith({
    GoalType? type,
    GoalPeriod? period,
    DateTime? startDate,
    DateTime? deadline,
    DateTime? endDate,
    bool clearPeriod = false,
    bool clearDeadline = false,
    bool clearEndDate = false,
  }) {
    return GoalFormState(
      type: type ?? this.type,
      period: clearPeriod ? null : period ?? this.period,
      startDate: startDate ?? this.startDate,
      deadline: clearDeadline ? null : deadline ?? this.deadline,
      endDate: clearEndDate ? null : endDate ?? this.endDate,
    );
  }
}
