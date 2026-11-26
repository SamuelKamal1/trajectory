import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/utils/styles.dart';

class SettingsListItem extends StatelessWidget {
  const SettingsListItem({
    super.key,
    required this.icon,
    required this.title,
    required this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final Widget trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          leading: Icon(
            icon,
            color: Theme.of(context).brightness == Brightness.light
                ? const Color(0xFF006B64)
                : const Color(0xFF66E0D4),
          ),
          title: Text(
            title,
            style: Styles.textStyle14(context),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          // Keep the control reachable on narrow screens with large text:
          // it scales down instead of consuming the whole tile width.
          trailing: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 140),
            child: FittedBox(fit: BoxFit.scaleDown, child: trailing),
          ),
          onTap: onTap,
        ),
      ),
    );
  }
}
