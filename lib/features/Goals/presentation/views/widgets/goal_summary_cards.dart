import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';

class GoalSummaryCards extends StatelessWidget {
  const GoalSummaryCards({super.key, required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: primaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle_outline, size: 20, color: primaryColor),
                const SizedBox(width: 6),
              ],
            ),
          ),
          const SizedBox(height: 5),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Styles.textStyle12.copyWith(
                  color: secondaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                value,
                style: Styles.textStyle16.copyWith(
                  color: secondaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
