import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_state.dart';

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
    final scheduleStatus = GoalState().scheduleStatus(currentGoal);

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
                      style: Styles.textStyle14.copyWith(
                        color: isCompleted ? primaryColor : null,
                      ),
                    ),
                  ),
                  Text(
                    scheduleStatus.label,
                    style: Styles.textStyle12.copyWith(
                      color: _statusColor(scheduleStatus),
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
                        ? (currentGoal.endDate == null
                              ? 'No end date'
                              : 'Ends: ${_formatDate(currentGoal.endDate!)}')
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

  Color _statusColor(GoalScheduleStatus status) {
    switch (status) {
      case GoalScheduleStatus.completed:
      case GoalScheduleStatus.onTrack:
        return primaryColor;
      case GoalScheduleStatus.atRisk:
        return Colors.orange.shade800;
      case GoalScheduleStatus.offTrack:
        return Colors.red.shade700;
    }
  }
}
