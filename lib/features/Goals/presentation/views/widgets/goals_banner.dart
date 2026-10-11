import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';

class GoalsBanner extends StatelessWidget {
  const GoalsBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final imageSize = (MediaQuery.sizeOf(context).width * 0.3).clamp(
      80.0,
      140.0,
    );

    return Container(
      decoration: BoxDecoration(
        color: primaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      padding: const EdgeInsets.all(15),
      child: Row(
        children: [
          Image(
            width: imageSize,
            height: imageSize,
            image: AssetImage('assets/images/goals.webp'),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('You have 5 active goals.', style: Styles.textStyle14),
                const SizedBox(height: 10),
                Text(
                  'Keep going, you\'re building your future!',
                  style: Styles.textStyle12.copyWith(color: Colors.black54),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
