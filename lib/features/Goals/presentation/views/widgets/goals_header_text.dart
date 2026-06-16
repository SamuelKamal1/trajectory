import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';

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
          style: Styles.textStyle26.copyWith(color: Colors.grey[800]),
        ),
        IconButton(
          color: primaryColor,
          iconSize: 28,
          focusColor: primaryColor,
          padding: const EdgeInsets.all(0),
          icon: Icon(Icons.add_rounded),
          onPressed: () {
            // Add goal functionality
          },
        ),
      ],
    );
  }
}
