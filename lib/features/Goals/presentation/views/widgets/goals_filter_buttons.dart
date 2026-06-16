import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';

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

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.all<Color>(
          isSelected ? primaryColor : Colors.transparent,
        ),
        foregroundColor: WidgetStateProperty.all<Color>(
          isSelected ? Colors.white : Colors.grey,
        ),
        shape: WidgetStateProperty.all<RoundedRectangleBorder>(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      child: Text(buttonText),
    );
  }
}
