import 'package:material_ui/material_ui.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';

class SettingsBanner extends StatelessWidget {
  const SettingsBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: primaryColor.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.eco, color: primaryColor, size: 60),
        ),
        const SizedBox(width: 20),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Stay Focused,",
              style: Styles.textStyle14(
                context,
              ).copyWith(fontWeight: FontWeight.normal),
            ),
            Text(
              "Keep Executing.",
              style: Styles.textStyle14(
                context,
              ).copyWith(fontWeight: FontWeight.normal),
            ),
          ],
        ),
      ],
    );
  }
}
