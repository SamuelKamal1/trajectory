import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';

class ActiveGoalsTile extends StatelessWidget {
  const ActiveGoalsTile({super.key, this.goal});

  final Goal? goal;

  @override
  Widget build(BuildContext context) {
    final currentGoal = goal;
    final progress = currentGoal?.progress ?? 0.7;
    final title = currentGoal?.title ?? 'Run a Marathon';
    final deadline = currentGoal?.deadline;
    final isCompleted = currentGoal?.isCompleted ?? false;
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
                : currentGoal?.type == GoalType.quantitative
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
                      style: Styles.textStyle14.copyWith(
                        color: isCompleted ? primaryColor : null,
                      ),
                    ),
                  ),
                  if (isCompleted)
                    Text(
                      'Completed',
                      style: Styles.textStyle12.copyWith(
                        color: primaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 5),
              LinearProgressIndicator(
                borderRadius: BorderRadius.circular(10),
                value: progress,
                color: progressColor,
                backgroundColor: Colors.grey[300],
              ),
              const SizedBox(height: 5),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    deadline == null
                        ? (currentGoal?.endDate == null
                              ? 'No end date'
                              : 'Ends: ${_formatDate(currentGoal!.endDate!)}')
                        : 'Deadline: ${_formatDate(deadline)}',
                    style: Styles.textStyle12,
                  ),
                  Text(
                    '${(progress * 100).round()}%',
                    style: Styles.textStyle12.copyWith(color: progressColor),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 15),
        Text(
          '${(progress * 100).round()}%',
          style: Styles.textStyle14.copyWith(
            color: progressColor,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) => '${date.year}-${date.month}-${date.day}';
}
