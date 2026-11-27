import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:trajectory/core/utils/quantity_display.dart';
import 'package:trajectory/core/widgets/planning_style.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';

/// Days in [from]..[to] (inclusive calendar days) the goal can be worked
/// on: every day, or only [availableWeekdays] when the goal limits them.
int _countPlanDays(DateTime from, DateTime to, List<int> availableWeekdays) {
  var count = 0;
  for (
    var day = from;
    !day.isAfter(to);
    day = day.add(const Duration(days: 1))
  ) {
    if (availableWeekdays.isEmpty || availableWeekdays.contains(day.weekday)) {
      count++;
    }
  }
  return count;
}

/// Quantitative goals whose actual progress is behind the linear pace
/// their start date and deadline imply. A goal recovers automatically
/// once the user logs enough progress, so no snooze or dismiss control
/// is needed. Goals without a deadline have no schedule to be behind.
List<({Goal goal, double behind})> behindScheduleGoals(
  List<Goal> goals,
  DateTime now,
) {
  final today = DateTime(now.year, now.month, now.day);
  final result = <({Goal goal, double behind})>[];
  for (final goal in goals) {
    if (goal.type != GoalType.quantitative ||
        goal.status != GoalStatus.active ||
        goal.needsReview) {
      continue;
    }
    final target = goal.targetValue;
    final deadline = goal.deadline;
    final unit = goal.unit;
    if (target == null || target <= 0 || deadline == null || unit == null) {
      continue;
    }
    final start = DateTime(
      goal.startDate.year,
      goal.startDate.month,
      goal.startDate.day,
    );
    final end = DateTime(deadline.year, deadline.month, deadline.day);
    if (today.isBefore(start)) continue;
    final totalDays = _countPlanDays(start, end, goal.availableWeekdays);
    if (totalDays <= 0) continue;
    final elapsedDays = _countPlanDays(
      start,
      today.isAfter(end) ? end : today,
      goal.availableWeekdays,
    );
    final expected = target * elapsedDays / totalDays;
    final behind = expected - goal.currentValue;
    if (behind > 0.001) {
      result.add((goal: goal, behind: behind));
    }
  }
  return result;
}

/// "You fell behind" indicator for quantitative goals on the Today
/// screen. Missed work for these goals is replanned forward instantly
/// (old rows become 'rescheduled'), so it never appears in the overdue
/// section; this notice is the visible signal. Same treatment as
/// PlanningNotice, in the orange of the overdue section heading.
class BehindScheduleNotice extends StatelessWidget {
  const BehindScheduleNotice({super.key, required this.goals});

  final List<Goal> goals;

  @override
  Widget build(BuildContext context) {
    final behind = behindScheduleGoals(goals, DateTime.now());
    if (behind.isEmpty) return const SizedBox.shrink();
    final accent = Theme.of(context).brightness == Brightness.light
        ? Colors.orange.shade800
        : Colors.orange.shade300;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: .07),
        border: Border.fromBorderSide(PlanningStyle.border(context)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.schedule_outlined, size: 22, color: accent),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.behindScheduleTitle,
                  style: TextStyle(color: accent, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                for (final item in behind)
                  Text(
                    context.l10n.behindScheduleLine(
                      item.goal.title,
                      quantityDisplay(
                        context,
                        item.behind,
                        item.goal.unit!,
                      ),
                    ),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      height: 1.5,
                    ),
                  ),
                const SizedBox(height: 6),
                Text(
                  context.l10n.behindScheduleFooter,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
