import 'package:material_ui/material_ui.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';

class GoalsFilterButtons extends StatelessWidget {
  const GoalsFilterButtons({
    super.key,
    required this.buttonText,
    required this.onPressed,
    this.isSelected = false,
  });

  final String buttonText;
  final void Function()? onPressed;
  final bool isSelected;

  static const double horizontalPadding = 10;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.all<Color>(
          isSelected ? primaryColor : Colors.transparent,
        ),
        foregroundColor: WidgetStateProperty.all<Color>(
          isSelected
              ? Theme.of(context).colorScheme.onPrimary
              : Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        shape: WidgetStateProperty.all<RoundedRectangleBorder>(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        padding: WidgetStateProperty.all<EdgeInsetsGeometry>(
          const EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: 8,
          ),
        ),
        // No minimum width and no expanded tap target: the chip is exactly
        // as wide as its label plus padding, which is what GoalsFilterRow
        // measures when deciding whether all chips fit in one row. The
        // default 64px minimum made real chips wider than the measurement,
        // so the selected chip could overflow past the frame on the right.
        minimumSize: WidgetStateProperty.all<Size>(const Size(0, 40)),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      // One fixed style for every filter: no per-chip shrinking. The color
      // is set explicitly because a custom style would otherwise override
      // the button's readable foreground colors.
      child: Text(
        buttonText,
        maxLines: 1,
        style: Styles.textStyle12(context).copyWith(
          color: isSelected
              ? Theme.of(context).colorScheme.onPrimary
              : Theme.of(context).colorScheme.onSurface,
        ),
      ),
    );
  }
}
