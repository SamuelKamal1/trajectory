import 'package:trajectory/core/utils/quantity_display.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/number_format.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/core/widgets/app_button.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';

Future<bool?> showDeleteGoalDialog(BuildContext context, Goal goal) {
  return showDialog<bool>(
    context: context,
    builder: (_) => _GoalDialog(
      icon: Icons.delete_outline_rounded,
      iconColor: Colors.red,
      title: context.l10n.deleteGoalConfirm,
      message: context.l10n.deleteGoalMessage(goal.title),
      primaryAction: context.l10n.deleteGoal,
      primaryColor: Colors.red,
      onPrimaryAction: () => Navigator.of(context).pop(true),
    ),
  );
}

Future<double?> showUpdateProgressDialog(BuildContext context, Goal goal) {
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
      backgroundColor: Theme.of(context).colorScheme.surface,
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
              style: Styles.textStyle18(
                context,
              ).copyWith(color: Theme.of(context).colorScheme.onSurface),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: Styles.textStyle14(context).copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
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
              text: context.l10n.cancel,
              backgroundColor: Theme.of(
                context,
              ).colorScheme.surfaceContainerHighest,
              foregroundColor: Theme.of(context).colorScheme.onSurface,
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
      text: widget.goal.needsReview
          ? ''
          : _formatNumber(widget.goal.currentValue),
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
      backgroundColor: Theme.of(context).colorScheme.surface,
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
                    child: Icon(Icons.trending_up_rounded, color: primaryColor),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      context.l10n.updateProgress,
                      style: Styles.textStyle18(context).copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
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
                  labelText: context.l10n.currentUnit(
                    widget.goal.unit ?? context.l10n.currentValue,
                  ),
                  hintText: context.l10n.hintEnterProgress,
                  helperText: widget.goal.needsReview
                      ? context.l10n.needsReview
                      : quantityDisplay(
                          context,
                          widget.goal.currentValue,
                          widget.goal.unit ?? '',
                        ),
                  labelStyle: Styles.textStyle14(context).copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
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
                  if (number == null || !number.isFinite || number < 0) {
                    return context.l10n.enterValueZeroOrMore;
                  }
                  final target = widget.goal.targetValue;
                  if (target != null && number > target) {
                    return context.l10n.cannotExceedTarget(
                      formatQuantity(target),
                    );
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              AppButton(
                text: context.l10n.saveProgress,
                backgroundColor: primaryColor,
                onPressedAction: () {
                  if (_formKey.currentState?.validate() ?? false) {
                    Navigator.of(context).pop(
                      _controller.text.trim() ==
                                  formatQuantity(widget.goal.currentValue) &&
                              !widget.goal.needsReview
                          ? widget.goal.currentValue
                          : double.parse(_controller.text.trim()),
                    );
                  }
                },
              ),
              const SizedBox(height: 8),
              AppButton(
                text: context.l10n.cancel,
                backgroundColor: Theme.of(
                  context,
                ).colorScheme.surfaceContainerHighest,
                foregroundColor: Theme.of(context).colorScheme.onSurface,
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

  String _formatNumber(double value) => formatQuantity(value);
}
