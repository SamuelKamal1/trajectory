import 'package:flutter/material.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_type_card.dart';

class GoalTypeSelector extends StatelessWidget {
  const GoalTypeSelector({
    super.key,
    required this.selectedType,
    required this.onChanged,
  });

  final GoalType selectedType;
  final ValueChanged<GoalType> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Goal Type',
          style: Styles.textStyle14.copyWith(color: Colors.grey[700]),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: GoalTypeCard(
                title: 'Quantitative',
                description: 'Pages, lessons, books',
                icon: Icons.menu_book_outlined,
                isSelected: selectedType == GoalType.quantitative,
                onTap: () => onChanged(GoalType.quantitative),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GoalTypeCard(
                title: 'Recurring',
                description: 'Reading, exercise, habits',
                icon: Icons.repeat_rounded,
                isSelected: selectedType == GoalType.recurring,
                onTap: () => onChanged(GoalType.recurring),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
