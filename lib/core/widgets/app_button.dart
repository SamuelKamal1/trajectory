import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/core/widgets/app_snakbars.dart';

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.text,
    this.onPressedAction,
    required this.backgroundColor,
  });

  final String text;
  final VoidCallback? onPressedAction;
  final Color backgroundColor;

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
          style: Styles.textStyle18.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
