import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';

class WelcomeWidget extends StatelessWidget {
  const WelcomeWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Welcome', style: Styles.textStyle26),
                const SizedBox(width: 10),
                Text(
                  'Back',
                  style: Styles.textStyle26.copyWith(color: Colors.grey[800]),
                ),
              ],
            ),
            Text('Ready To Make Some Progress?', style: Styles.textStyle12),
          ],
        ),
        Row(
          children: [
            Text('Today, ', style: Styles.textStyle18),
            Text(
              'June 10',
              style: Styles.textStyle18.copyWith(color: primaryColor),
            ),
          ],
        ),
      ],
    );
  }
}
