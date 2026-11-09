import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/core/widgets/app_button.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';

Future<bool?> showDeleteGoalDialog(BuildContext context, Goal goal) {
  return showDialog<bool>(
    context: context,
    builder: (_) => _GoalDialog(
      icon: Icons.delete_outline_rounded,
      iconColor: Colors.red,
      title: 'Delete goal?',
      message: 'This will permanently delete "${goal.title}".',
      primaryAction: 'Delete Goal',
      primaryColor: Colors.red,
      onPrimaryAction: () => Navigator.of(context).pop(true),
    ),
  );
}

Future<double?> showUpdateProgressDialog(
  BuildContext context,
  Goal goal,
) {
  return showDialog<double>(
    context: context,
    builder: (_) => _ProgressDialog(goal: goal),
  );
}

class _GoalDialog extends StatelessWidget {
  const _GoalDialog({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.message,
    required this.primaryAction,
    required this.primaryColor,
    required this.onPrimaryAction,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String message;
  final String primaryAction;
  final Color primaryColor;
  final VoidCallback onPrimaryAction;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: iconColor, size: 30),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: Styles.textStyle18.copyWith(color: secondaryColor),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: Styles.textStyle14.copyWith(
                color: Colors.grey[600],
                fontWeight: FontWeight.normal,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            AppButton(
              text: primaryAction,
              backgroundColor: primaryColor,
              onPressedAction: onPrimaryAction,
            ),
            const SizedBox(height: 8),
            AppButton(
              text: 'Cancel',
              backgroundColor: Colors.grey.shade300,
              onPressedAction: () => Navigator.of(context).pop(false),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressDialog extends StatefulWidget {
  const _ProgressDialog({required this.goal});

  final Goal goal;

  @override
  State<_ProgressDialog> createState() => _ProgressDialogState();
}

class _ProgressDialogState extends State<_ProgressDialog> {
  late final TextEditingController _controller;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: _formatNumber(widget.goal.currentValue),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.trending_up_rounded,
                      color: primaryColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Update progress',
                      style: Styles.textStyle18.copyWith(color: secondaryColor),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _controller,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Current ${widget.goal.unit ?? 'value'}',
                  hintText: 'Enter progress',
                  labelStyle: Styles.textStyle14.copyWith(
                    color: Colors.grey[400],
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 15),
                  focusedBorder: _border(primaryColor),
                  enabledBorder: _border(
                    const Color.fromARGB(255, 222, 222, 222),
                  ),
                  errorBorder: _border(Colors.red),
                  focusedErrorBorder: _border(Colors.red),
                  border: _border(Colors.grey),
                ),
                validator: (value) {
                  final number = double.tryParse(value?.trim() ?? '');
                  return number == null || number < 0
                      ? 'Enter a value of zero or greater'
                      : null;
                },
              ),
              const SizedBox(height: 20),
              AppButton(
                text: 'Save Progress',
                backgroundColor: primaryColor,
                onPressedAction: () {
                  if (_formKey.currentState?.validate() ?? false) {
                    Navigator.of(context).pop(
                      double.parse(_controller.text.trim()),
                    );
                  }
                },
              ),
              const SizedBox(height: 8),
              AppButton(
                text: 'Cancel',
                backgroundColor: Colors.grey.shade300,
                onPressedAction: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  OutlineInputBorder _border(Color color) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: color),
    );
  }

  String _formatNumber(double value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toString();
}
