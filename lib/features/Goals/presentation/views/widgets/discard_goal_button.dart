import 'package:flutter/material.dart';
import 'package:trajectory/core/utils/styles.dart';

class DiscardGoalButton extends StatefulWidget {
  const DiscardGoalButton({super.key});

  @override
  State<DiscardGoalButton> createState() => _DiscardGoalButtonState();
}

class _DiscardGoalButtonState extends State<DiscardGoalButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          color: _isHovered
              ? Colors.red.withValues(alpha: 0.8)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: ElevatedButton(
          onHover: (isHovered) {
            setState(() => _isHovered = isHovered);
          },
          style: ButtonStyle(
            elevation: WidgetStateProperty.all(0),
            backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
            foregroundColor: const WidgetStatePropertyAll(Colors.white),
            overlayColor: WidgetStateProperty.all(Colors.transparent),
            shape: WidgetStateProperty.all(
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeInOut,
            style: Styles.textStyle18.copyWith(
              color: _isHovered ? Colors.white : Colors.red,
              fontWeight: FontWeight.normal,
            ),
            child: const Text('Discard Goal'),
          ),
        ),
      ),
    );
  }
}
