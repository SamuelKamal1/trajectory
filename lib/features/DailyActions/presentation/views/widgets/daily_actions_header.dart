import 'package:flutter/material.dart';
import 'package:trajectory/core/utils/styles.dart';

class DailyActionsHeader extends StatelessWidget {
  const DailyActionsHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Daily Actions',
          style: Styles.textStyle26.copyWith(color: Colors.grey[800]),
        ),
        const SizedBox(height: 10),
        Text(
          'Today, June 10',
          style: Styles.textStyle16.copyWith(color: Colors.grey[600]),
        ),
      ],
    );
  }
}
