import 'package:flutter/material.dart';
import 'package:trajectory/core/widgets/custom_circular_progress_indicator_widget.dart';

class SummaryBox extends StatelessWidget {
  const SummaryBox({super.key, required this.content, this.title});

  final Widget content;
  final Text? title;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ?title,
          const SizedBox(height: 10),
          Row(
            children: [
              CustomCircularProgressIndicator(),
              const Spacer(),
              content,
            ],
          ),
        ],
      ),
    );
  }
}
