import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';

class AppSnakbars {
  AppSnakbars._();

  static void showSuccess(BuildContext context, {required String message}) {
    _showSnackBar(context, message: message, color: primaryColor);
  }

  static void showError(BuildContext context, {required String message}) {
    _showSnackBar(context, message: message, color: Colors.red);
  }

  static void showInfo(BuildContext context, {required String message}) {
    _showSnackBar(context, message: message, color: Colors.yellow);
  }

  static void _showSnackBar(
    BuildContext context, {
    required String message,
    required Color color,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: Styles.textStyle14.copyWith(color: Colors.white),
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
