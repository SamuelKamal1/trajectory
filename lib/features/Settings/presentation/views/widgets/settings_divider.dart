import 'package:material_ui/material_ui.dart';

class SettingsDivider extends StatelessWidget {
  const SettingsDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: 0.75,
      child: Divider(height: 1, color: Colors.grey.withValues(alpha: 0.15)),
    );
  }
}
