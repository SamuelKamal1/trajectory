import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/action_buttons.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/add_goal_bottom_sheet.dart';

class GoalsHeaderText extends StatelessWidget {
  const GoalsHeaderText({super.key});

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
          onPressedAction: () => addGoalBottomSheet(context),
          iconSize: 28,
        ),
      ],
    );
  }
}
