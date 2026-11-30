import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:trajectory/core/utils/quantity_display.dart';
import 'package:trajectory/core/widgets/planning_style.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_state.dart';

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

/// The planner reports capacity gaps separately from the visible action window,
/// which usually ends today. Never infer full-plan coverage from those rows.
List<({Goal goal, double behind, bool expired})> scheduleWarnings(
  List<Goal> goals,
  DateTime now,
  DailyActionState plan, {
  bool expiredOnly = false,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final uncovered = <String>{
    ...plan.infeasibleGoalIds,
    for (final conflict in plan.scheduleConflicts) conflict.goalId,
  };
  final pace = {
    for (final item in behindScheduleGoals(goals, now))
      item.goal.id: item.behind,
  };
  final warnings = <({Goal goal, double behind, bool expired})>[];
  for (final goal in goals) {
    if (goal.type != GoalType.quantitative ||
        goal.status != GoalStatus.active ||
        goal.needsReview ||
        goal.deadline == null ||
        goal.unit == null ||
        goal.targetValue == null ||
        goal.targetValue! <= 0 ||
        goal.targetValue! - goal.currentValue <= 0.001 ||
        plan.shortfalls.containsKey(goal.id)) {
      continue;
    }
    final deadline = goal.deadline!;
    final expired = DateTime(
      deadline.year,
      deadline.month,
      deadline.day,
    ).isBefore(today);
    if (expired) {
      warnings.add((
        goal: goal,
        behind: goal.targetValue! - goal.currentValue,
        expired: true,
      ));
    } else if (!expiredOnly &&
        plan.status == DailyActionStatusState.loaded &&
        uncovered.contains(goal.id) &&
        pace.containsKey(goal.id)) {
      warnings.add((goal: goal, behind: pace[goal.id]!, expired: false));
    }
  }
  return warnings;
}

/// Only actionable schedule warnings: expired work, or a planner gap not
/// already explained by the goal's shortfall card. Replanning alone is not
/// a warning. Expired work remains visible even when no action rows exist.
class BehindScheduleNotice extends StatelessWidget {
  const BehindScheduleNotice({
    super.key,
    required this.goals,
    required this.plan,
    this.expiredOnly = false,
  });

  final List<Goal> goals;
  final DailyActionState plan;
  final bool expiredOnly;

  @override
  Widget build(BuildContext context) {
    final warnings = scheduleWarnings(
      goals,
      DateTime.now(),
      plan,
      expiredOnly: expiredOnly,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final expired in [true, false])
          if (warnings.any((item) => item.expired == expired))
            _SchedulePanel(
              expired: expired,
              items: warnings.where((item) => item.expired == expired).toList(),
            ),
      ],
    );
  }
}

class _SchedulePanel extends StatelessWidget {
  const _SchedulePanel({required this.expired, required this.items});

  final bool expired;
  final List<({Goal goal, double behind, bool expired})> items;

  @override
  Widget build(BuildContext context) {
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
                  expired
                      ? context.l10n.scheduleExpiredTitle
                      : context.l10n.scheduleUncoveredTitle,
                  style: TextStyle(color: accent, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                for (final item in items)
                  Text(
                    expired
                        ? context.l10n.scheduleExpiredLine(
                            item.goal.title,
                            quantityDisplay(
                              context,
                              item.behind,
                              item.goal.unit!,
                            ),
                          )
                        : context.l10n.scheduleUncoveredLine(item.goal.title),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      height: 1.5,
                    ),
                  ),
                const SizedBox(height: 6),
                Text(
                  expired
                      ? context.l10n.scheduleExpiredFooter
                      : context.l10n.scheduleUncoveredFooter,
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
