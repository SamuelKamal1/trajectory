import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';

class OverallText extends StatelessWidget {
  const OverallText({
    super.key,
    required this.onTrackCount,
    required this.atRiskCount,
    required this.offTrackCount,
  });

  final int onTrackCount;
  final int atRiskCount;
  final int offTrackCount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('On Track'),
            const SizedBox(height: 10),
            const Text('At Risk'),
            const SizedBox(height: 10),
            const Text('Off Track'),
          ],
        ),
        const SizedBox(width: 70),
        Column(
          children: [
            Text('$onTrackCount', style: TextStyle(color: primaryColor)),
            const SizedBox(height: 10),
            Text('$atRiskCount', style: TextStyle(color: Colors.orange)),
            const SizedBox(height: 10),
            Text('$offTrackCount', style: TextStyle(color: Colors.red)),
          ],
        ),
      ],
    );
  }
}
