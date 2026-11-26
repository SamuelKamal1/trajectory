import 'package:material_ui/material_ui.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';

class CustomCircularProgressIndicator extends StatelessWidget {
  const CustomCircularProgressIndicator({super.key, this.progress = 0.7});

  final double progress;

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
            value: progress.clamp(0, 1).toDouble(),
            backgroundColor: Colors.grey[300],
            color: primaryColor,
          ),
        ),
        Text(
          '${(progress.clamp(0, 1) * 100).round()}%',
          style: Styles.textStyle18(context),
        ),
      ],
    );
  }
}
