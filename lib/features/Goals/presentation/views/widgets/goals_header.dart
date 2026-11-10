import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/action_buttons.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/add_goal_bottom_sheet.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';

class GoalsHeaderText extends StatelessWidget {
  const GoalsHeaderText({super.key, this.onGoalAdded});

  final Future<void> Function(Goal)? onGoalAdded;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Goals',
          style: Styles.textStyle26.copyWith(color: secondaryColor),
        ),
        ActionButtons(
          icon: Icons.add_rounded,
          onPressedAction: () async {
            final goal = await addGoalBottomSheet(context);
            if (goal != null) {
              await onGoalAdded?.call(goal);
            }
          },
          iconSize: 28,
        ),
      ],
    );
  }
}
