import 'package:flutter/material.dart';

class OverallText extends StatelessWidget {
  const OverallText({super.key});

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
            const Text('0', style: TextStyle(color: Colors.green)),
            const SizedBox(height: 10),
            const Text('0', style: TextStyle(color: Colors.orange)),
            const SizedBox(height: 10),
            const Text('0', style: TextStyle(color: Colors.red)),
          ],
        ),
      ],
    );
  }
}
