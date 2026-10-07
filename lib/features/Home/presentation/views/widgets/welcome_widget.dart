import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';

class WelcomeWidget extends StatelessWidget {
  const WelcomeWidget({super.key});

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
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  children: [
                    Text('Welcome', style: Styles.textStyle26),
                    const SizedBox(width: 10),
                    Text(
                      'Back',
                      style: Styles.textStyle26.copyWith(
                        color: Colors.grey[800],
                      ),
                    ),
                  ],
                ),
              ),
              Text('Ready To Make Some Progress?', style: Styles.textStyle12),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final date = _currentDate();
              if (constraints.maxWidth < 160) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Today,', style: Styles.textStyle18),
                    Text(
                      date,
                      style: Styles.textStyle18.copyWith(color: primaryColor),
                      textAlign: TextAlign.end,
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
        ),
      ],
    );
  }
}
