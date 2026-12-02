import 'package:trajectory/core/motion/animated_progress.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';

class CustomCircularProgressIndicator extends StatelessWidget {
  const CustomCircularProgressIndicator({
    super.key,
    this.progress = 0.7,
    this.label,
  });

  final double progress;

  /// Replaces the percentage in the middle, for a value that has no rate yet.
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        SizedBox(
          width: 80,
          height: 80,
          child: AnimatedProgress(
            value: progress.clamp(0, 1).toDouble(),
            builder: (context, value) => CircularProgressIndicator(
              strokeCap: StrokeCap.round,
              strokeWidth: 5,
              value: value,
              backgroundColor: Colors.grey[300],
              color: primaryColor,
            ),
          ),
        ),
        Text(
          label ?? '${(progress.clamp(0, 1) * 100).round()}%',
          style: Styles.textStyle18(context),
        ),
      ],
    );
  }
}
