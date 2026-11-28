import 'package:trajectory/features/Goals/data/models/models.dart';
import '../models/daily_action.dart';
import '../models/daily_action_status.dart';

class Workload {
  const Workload(this.knownMinutes, this.unknownGoalIds);
  final double knownMinutes;
  final Set<String> unknownGoalIds;
  bool exceeds(double? budget) => budget != null && knownMinutes > budget;
}

Workload workloadForDay(
  List<Goal> goals,
  List<DailyAction> actions,
  DateTime day,
) {
  var minutes = 0.0;
  final unknown = <String>{};
  for (final a in actions) {
    if (a.actionDate.year != day.year ||
        a.actionDate.month != day.month ||
        a.actionDate.day != day.day ||
        a.status == DailyActionStatus.skipped ||
        a.status == DailyActionStatus.rescheduled) {
      continue;
    }
    final g = goals.where((g) => g.id == a.goalId).firstOrNull;
    if (g == null || g.needsReview) {
      continue;
    }
    final rate = g.type == GoalType.recurring && g.durationMinutes != null
        ? 1.0
        : g.minutesPerUnit;
    if (rate == null) {
      unknown.add(g.id);
    } else {
      minutes += a.plannedValue * rate;
    }
  }
  return Workload(minutes, unknown);
}

/// Minutes of work that was postponed off [day] (rows marked rescheduled).
/// Only goals with a known minutes-per-unit count; habits keep their days.
double movedOffMinutesForDay(
  List<Goal> goals,
  List<DailyAction> actions,
  DateTime day,
) {
  var minutes = 0.0;
  for (final a in actions) {
    if (a.actionDate.year != day.year ||
        a.actionDate.month != day.month ||
        a.actionDate.day != day.day ||
        a.status != DailyActionStatus.rescheduled) {
      continue;
    }
    final g = goals.where((g) => g.id == a.goalId).firstOrNull;
    if (g == null || g.needsReview || g.type != GoalType.quantitative) {
      continue;
    }
    final rate = g.minutesPerUnit;
    if (rate != null) minutes += a.plannedValue * rate;
  }
  return minutes;
}
