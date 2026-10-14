import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';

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
            'Goal Title',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Styles.textStyle26.copyWith(
              fontSize: (MediaQuery.sizeOf(context).width * 0.065)
                  .clamp(20.0, 26.0)
                  .toDouble(),
            ),
          ),
        ),
        Row(
          children: [
            IconButton(
              color: primaryColor,
              iconSize: 28,
              focusColor: primaryColor,
              padding: const EdgeInsets.all(0),
              icon: Icon(Icons.edit_rounded),
              onPressed: () {
                // Handle edit button press
              },
            ),
            IconButton(
              color: primaryColor,
              iconSize: 28,
              focusColor: primaryColor,
              padding: const EdgeInsets.all(0),
              icon: Icon(Icons.arrow_forward_ios_rounded),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      ],
    );
  }
}
