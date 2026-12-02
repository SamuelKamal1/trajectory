import 'package:trajectory/core/motion/animated_progress.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/date_format.dart';
import 'package:trajectory/core/utils/empty_value.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_shortfall_card.dart';

class ActiveGoalsTile extends StatelessWidget {
  const ActiveGoalsTile({super.key, required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final currentGoal = goal;
    final progress = currentGoal.progress;
    final title = currentGoal.title;
    final deadline = currentGoal.deadline;
    final isCompleted = currentGoal.isCompleted;
    final progressColor = primaryColor;

    return Row(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: progressColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Icon(
            isCompleted
                ? Icons.check_circle_rounded
                : currentGoal.type == GoalType.quantitative
                ? Icons.track_changes_rounded
                : Icons.repeat_rounded,
            color: progressColor,
          ),
        ),
        SizedBox(width: 15),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Styles.textStyle14(
                        context,
                      ).copyWith(color: isCompleted ? primaryColor : null),
                    ),
                  ),
                  if (!isCompleted) GoalShortfallBadge(goalId: currentGoal.id),
                ],
              ),
              if (currentGoal.type == GoalType.recurring)
                Text(
                  context.l10n.adherenceToDate,
                  style: Styles.textStyle12(context),
                ),
              const SizedBox(height: 5),
              AnimatedProgress(
                value: progress,
                builder: (context, value) => LinearProgressIndicator(
                  borderRadius: BorderRadius.circular(10),
                  value: value,
                  color: progressColor,
                  backgroundColor: Theme.of(
                    context,
                  ).colorScheme.surfaceContainerHighest,
                ),
              ),
              const SizedBox(height: 5),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      deadline == null
                          ? (currentGoal.endDate == null
                                ? (currentGoal.type == GoalType.recurring
                                      ? context.l10n.ongoing
                                      : context.l10n.noEndDate)
                                : context.l10n.endsDate(
                                    _formatDate(context, currentGoal.endDate!),
                                  ))
                          : context.l10n.deadlineDate(
                              _formatDate(context, deadline),
                            ),
                      style: Styles.textStyle12(context),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 15),
        Text(
          currentGoal.needsReview
              ? context.l10n.needsReview
              : currentGoal.showsAdherenceDash
              ? emptyValueDash
              : '${(progress * 100).round()}%',
          style: Styles.textStyle14(
            context,
          ).copyWith(color: progressColor, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  String _formatDate(BuildContext context, DateTime date) => formatShortDate(
    date,
    locale: Localizations.localeOf(context).languageCode,
  );
}
