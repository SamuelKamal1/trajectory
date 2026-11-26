import 'package:material_ui/material_ui.dart';
import 'package:trajectory/constant.dart';

class ActionButtons extends StatelessWidget {
  const ActionButtons({
    super.key,
    required this.icon,
    required this.onPressedAction,
    required this.iconSize,
  });

  final IconData icon;
  final VoidCallback? onPressedAction;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      color: primaryColor,
      iconSize: iconSize,
      focusColor: primaryColor,
      padding: const EdgeInsets.all(0),
      icon: Icon(icon),
      onPressed: onPressedAction,
    );
  }
}
