import 'package:flutter/material.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/date_info_widget.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';

class DateSectionWidget extends StatelessWidget {
  const DateSectionWidget({super.key, required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          DateInfoWidget(
            dateType: 'Start Date',
            dateValue: _formatDate(goal.startDate),
          ),
          VerticalDivider(width: 10, thickness: 1, color: Colors.grey[400]),
          DateInfoWidget(
            dateType: goal.type == GoalType.quantitative
                ? 'Deadline'
                : 'End Date',
            dateValue: _formatDate(
              goal.type == GoalType.quantitative ? goal.deadline : goal.endDate,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) {
      return 'Not set';
    }
    return '${date.year}-${date.month}-${date.day}';
  }
}
