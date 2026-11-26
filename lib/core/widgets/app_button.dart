import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/utils/styles.dart';

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.text,
    this.onPressedAction,
    required this.backgroundColor,
    this.foregroundColor,
  });

  final String text;
  final VoidCallback? onPressedAction;
  final Color backgroundColor;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        onPressed: () {
          onPressedAction?.call();
        },
        child: Text(
          text,
          style: Styles.textStyle18(context).copyWith(
            color: foregroundColor ?? Colors.white,
            fontWeight: FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
