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

    return Row(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: primaryColor.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Icon(
            currentGoal?.type == GoalType.quantitative
                ? Icons.track_changes_rounded
                : Icons.repeat_rounded,
            color: Color.fromARGB(255, 0, 153, 143),
          ),
        ),
        SizedBox(width: 15),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Styles.textStyle14),
              const SizedBox(height: 5),
              LinearProgressIndicator(
                borderRadius: BorderRadius.circular(10),
                value: progress,
                color: primaryColor,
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
                    style: Styles.textStyle12,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 15),
        Text(
          '${(progress * 100).round()}%',
          style: Styles.textStyle14.copyWith(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) => '${date.year}-${date.month}-${date.day}';
}
