import 'daily_action.dart';

class GoalPlanningResult {
  const GoalPlanningResult({
    required this.completedAmount,
    required this.remainingAmount,
    required this.actions,
  });

  final double completedAmount;
  final double remainingAmount;
  final List<DailyAction> actions;

  List<DailyAction> get plannedActions => actions;
}
