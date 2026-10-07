import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';

class DailyActionsHeader extends StatelessWidget {
  const DailyActionsHeader({super.key});

  String _currentDate() {
    final now = DateTime.now();
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return '${months[now.month - 1]} ${now.day}';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Daily Actions',
          style: Styles.textStyle26.copyWith(color: Colors.grey[800]),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final date = _currentDate();

            if (constraints.maxWidth < 160) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Today, ', style: Styles.textStyle18),
                  Text(
                    date,
                    style: Styles.textStyle18.copyWith(color: primaryColor),
                  ),
                ],
              );
            }

            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Today, ', style: Styles.textStyle18),
                Text(
                  date,
                  style: Styles.textStyle18.copyWith(color: primaryColor),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
