import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/action_buttons.dart';

class GoalsDetailsHeader extends StatelessWidget {
  const GoalsDetailsHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            'Goal Details',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Styles.textStyle26.copyWith(
              fontSize: (MediaQuery.sizeOf(context).width * 0.065)
                  .clamp(20.0, 26.0)
                  .toDouble(),
              color: secondaryColor,
            ),
          ),
        ),
        Row(
          children: [
            ActionButtons(
              icon: Icons.edit_rounded,
              onPressedAction: () {
                // Implement your edit action here
              },
              iconSize: 24,
            ),
            ActionButtons(
              icon: Icons.arrow_forward_ios_rounded,
              onPressedAction: () {
                Navigator.of(context).pop();
              },
              iconSize: 22,
            ),
          ],
        ),
      ],
    );
  }
}
