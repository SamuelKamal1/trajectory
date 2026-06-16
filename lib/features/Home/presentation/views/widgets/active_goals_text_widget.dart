import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';

class ActiveGoalsText extends StatelessWidget {
  const ActiveGoalsText({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text('Active Goals', style: Styles.textStyle18),
        const Spacer(),
        TextButton(
          onPressed: () {},
          style: TextButton.styleFrom(
            foregroundColor: primaryColor,
            textStyle: Styles.textStyle16,
          ),
          child: const Text('See All'),
        ),
      ],
    );
  }
}
