import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';

class ActiveGoalsTile extends StatelessWidget {
  const ActiveGoalsTile({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: primaryColor.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Icon(
            Icons.directions_run,
            color: Color.fromARGB(255, 0, 153, 143),
          ),
        ),
        SizedBox(width: 15),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Run a Marathon', style: Styles.textStyle14),
              const SizedBox(height: 5),
              LinearProgressIndicator(
                borderRadius: BorderRadius.circular(10),
                value: 0.7,
                color: primaryColor,
                backgroundColor: Colors.grey[300],
              ),
              const SizedBox(height: 5),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Target: Dec 20, 2026', style: Styles.textStyle12),
                  Text('128 days left', style: Styles.textStyle12),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 15),
        Text(
          '70%',
          style: Styles.textStyle14.copyWith(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
