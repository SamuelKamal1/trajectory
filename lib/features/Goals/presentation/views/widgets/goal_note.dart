import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';

class GoalNotes extends StatelessWidget {
  const GoalNotes({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: primaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        'This is a note about the goal. It can contain important information or reminders related to the goal.',
        style: Styles.textStyle14.copyWith(color: Colors.grey[700]),
      ),
    );
  }
}
