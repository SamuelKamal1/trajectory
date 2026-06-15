import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/features/Home/presentation/views/widgets/overall_circular_progress_indicator_widget.dart';
import 'package:trajectory/features/Home/presentation/views/widgets/overall_text_widget.dart';

class OverallBox extends StatelessWidget {
  const OverallBox({super.key});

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
          Text('Overall Progress', style: Styles.textStyle14),
          const SizedBox(height: 10),
          Row(
            children: [
              OverallCircularProgressIndicator(),
              const Spacer(),
              OverallText(),
            ],
          ),
        ],
      ),
    );
  }
}
