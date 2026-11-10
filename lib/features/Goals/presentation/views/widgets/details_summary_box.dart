import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/core/widgets/summary_box_widget.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_summary_cards.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';

class DetailsSummaryBox extends StatelessWidget {
  const DetailsSummaryBox({super.key, required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    return SummaryBox(
      showSpacer: false,
      progress: goal.progress,
      content: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Current Progress',
              style: Styles.textStyle16.copyWith(
                color: secondaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            Row(
              children: [
                Text(
                  _formatNumber(goal.currentValue),
                  style: Styles.textStyle26.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 24,
                  ),
                ),
                Text(' / ', style: Styles.textStyle18),
                Text(
                  goal.targetValue == null
                      ? 'Habit'
                      : _formatNumber(goal.targetValue!),
                  style: Styles.textStyle18,
                ),
              ],
            ),
          ],
        ),
      ),
      bottomContent: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(
          children: [
            Expanded(
              child: GoalSummaryCards(
                title: goal.type == GoalType.quantitative
                    ? 'Progress'
                    : 'Status',
                value: goal.type == GoalType.quantitative
                    ? '${(goal.progress * 100).round()}%'
                    : (goal.isCompleted ? 'Done' : 'Active'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GoalSummaryCards(
                title: 'Type',
                value: goal.type == GoalType.quantitative
                    ? 'Quantity'
                    : 'Habit',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GoalSummaryCards(
                title: goal.type == GoalType.quantitative
                    ? 'Status'
                    : 'Schedule',
                value: goal.type == GoalType.quantitative
                    ? goal.status.label
                    : _scheduleLabel,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatNumber(double value) => value.round().toString();

  String get _scheduleLabel {
    final frequency = goal.frequency;
    final period = goal.period;
    if (frequency == null || period == null) {
      return 'Not set';
    }
    return '$frequency/${period.value}';
  }
}
