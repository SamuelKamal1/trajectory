import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';

class OverallCircularProgressIndicator extends StatelessWidget {
  const OverallCircularProgressIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        SizedBox(
          width: 80,
          height: 80,
          child: CircularProgressIndicator(
            strokeCap: StrokeCap.round,
            strokeWidth: 5,
            value: 0.7,
            backgroundColor: Colors.grey[300],
            color: primaryColor,
          ),
        ),
        Text('70%', style: Styles.textStyle18),
      ],
    );
  }
}
