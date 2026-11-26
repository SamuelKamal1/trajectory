import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/widgets/planning_style.dart';
import 'package:trajectory/core/widgets/planning_notice.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_form_cubit.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/core/utils/quantity_display.dart';

/// Offers changes for explicit user selection. Never commits a goal.
Future<void> showPlanRecovery(BuildContext context, GoalFormCubit model) async {
  final goal = model.createGoal();
  final now = DateTime.now();
  final today = DateTime.utc(now.year, now.month, now.day);
  final start = goal.startDate.isAfter(today) ? goal.startDate : today;
  final cap = goal.dailyCap;
  DateTime? suggestedEnd;
  double? suggestedTarget;
  if (goal.type == GoalType.quantitative && cap != null) {
    final integerRemaining =
        ((goal.targetValue! - goal.currentValue) * 100).round() % 100 == 0;
    final perDay = integerRemaining && cap >= 1
        ? cap.floorToDouble()
        : (cap * 100).floor() / 100;
    if (perDay > 0) {
      var amount = 0.0;
      var day = start;
      final last = goal.deadline ?? goal.endDate!;
      var possible = 0.0;
      for (var i = 0; i < 3660; i++, day = day.add(const Duration(days: 1))) {
        if (goal.availableWeekdays.isNotEmpty &&
            !goal.availableWeekdays.contains(day.weekday)) {
          continue;
        }
        amount += perDay;
        if (!day.isAfter(last)) possible += perDay;
        if (suggestedEnd == null &&
            amount + 0.000001 >= goal.targetValue! - goal.currentValue) {
          suggestedEnd = day;
        }
        if (day.isAfter(last) && suggestedEnd != null) break;
      }
      if (possible > 0) {
        suggestedTarget = ((goal.currentValue + possible) * 100).floor() / 100;
      }
    }
  }
  if (!context.mounted) return;
  final chosen = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Theme.of(ctx).colorScheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: PlanningStyle.shape(ctx),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      title: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.event_busy_outlined, color: PlanningStyle.accent(ctx)),
          const SizedBox(width: 10),
          Expanded(child: Text(context.l10n.planCannotFit)),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PlanningNotice(message: context.l10n.planRecoveryHelp),
            if (suggestedEnd != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: FilledButton.icon(
                  style: PlanningStyle.button(ctx),
                  onPressed: () => Navigator.pop(ctx, 'date'),
                  icon: const Icon(Icons.event_available_outlined, size: 18),
                  label: Text(
                    '${context.l10n.useSuggestedDeadline}: ${MaterialLocalizations.of(ctx).formatMediumDate(suggestedEnd)}',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            if (suggestedTarget != null && suggestedTarget < goal.targetValue!)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: PlanningStyle.accent(ctx),
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.all(12),
                  ),
                  onPressed: () => Navigator.pop(ctx, 'target'),
                  icon: const Icon(Icons.trending_down_rounded, size: 18),
                  label: Text(
                    '${context.l10n.useSmallerTarget}: ${quantityDisplay(ctx, suggestedTarget, goal.unit ?? '')}',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            const SizedBox(height: 10),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: PlanningStyle.accent(ctx),
                minimumSize: const Size(0, 48),
              ),
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.l10n.editLimits),
            ),
          ],
        ),
      ),
    ),
  );
  if (chosen == 'date') model.setDeadline(suggestedEnd);
  if (chosen == 'target') {
    model.targetValueController.text = suggestedTarget!.toString();
  }
}
