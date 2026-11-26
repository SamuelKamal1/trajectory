import 'package:material_ui/material_ui.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';

class AppSnakbars {
  AppSnakbars._();

  static void showSuccess(
    BuildContext context, {
    required String message,
    SnackBarAction? action,
    Duration duration = const Duration(seconds: 3),
  }) {
    _showSnackBar(
      context,
      message: message,
      color: primaryColor,
      action: action,
      duration: duration,
    );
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
    SnackBarAction? action,
    Duration duration = const Duration(seconds: 3),
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: Styles.textStyle14(context).copyWith(color: Colors.white),
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        duration: duration,
        // Flutter keeps action snackbars until interaction unless explicitly timed.
        persist: false,
        action: action,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
