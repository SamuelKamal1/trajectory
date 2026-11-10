import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';

class GoalDateField extends StatelessWidget {
  const GoalDateField({
    super.key,
    required this.label,
    this.isRequired = false,
    this.firstDate,
    this.onChanged,
    this.selectedDate,
  });

  final String label;
  final bool isRequired;
  final DateTime? firstDate;
  final ValueChanged<DateTime>? onChanged;
  final DateTime? selectedDate;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: TextFormField(
        readOnly: true,
        key: ValueKey(selectedDate),
        initialValue: selectedDate == null
            ? ''
            : MaterialLocalizations.of(context).formatMediumDate(selectedDate!),
        validator: isRequired && selectedDate == null
            ? (_) => '$label is required'
            : null,
        onTap: () => _pickDate(context),
        decoration: goalFieldDecoration(label, 'Select date', isRequired),
      ),
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final firstDate = this.firstDate ?? DateTime(2000);
    final date = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? (firstDate.isAfter(now) ? firstDate : now),
      firstDate: firstDate,
      lastDate: DateTime(2100),
      builder: (context, child) {
        final theme = Theme.of(context);
        return Theme(
          data: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(
              primary: primaryColor,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: secondaryColor,
            ),
            datePickerTheme: DatePickerThemeData(
              backgroundColor: Colors.white,
              headerBackgroundColor: primaryColor,
              headerForegroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              todayBorder: BorderSide(color: primaryColor),
              todayForegroundColor: WidgetStatePropertyAll(primaryColor),
              todayBackgroundColor: WidgetStatePropertyAll(
                primaryColor.withValues(alpha: 0.12),
              ),
              dayForegroundColor: WidgetStatePropertyAll(secondaryColor),
              weekdayStyle: Styles.textStyle12.copyWith(
                color: secondaryColor,
                fontWeight: FontWeight.bold,
              ),
              yearStyle: Styles.textStyle14.copyWith(color: secondaryColor),
            ),
          ),
          child: child!,
        );
      },
    );

    if (date != null) {
      onChanged?.call(date);
    }
  }
}

InputDecoration goalFieldDecoration(
  String label,
  String hintText, [
  bool isRequired = true,
]) {
  return InputDecoration(
    labelText: isRequired ? '$label *' : '$label (Optional)',
    hintText: hintText,
    labelStyle: Styles.textStyle14.copyWith(color: Colors.grey[400]),
    hintStyle: Styles.textStyle14.copyWith(
      color: Colors.grey[400],
      fontWeight: FontWeight.normal,
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 15),
    focusedBorder: _goalFieldBorder(primaryColor),
    enabledBorder: _goalFieldBorder(const Color.fromARGB(255, 222, 222, 222)),
    errorBorder: _goalFieldBorder(Colors.red),
    focusedErrorBorder: _goalFieldBorder(Colors.red),
    errorStyle: Styles.textStyle12.copyWith(color: Colors.red),
    border: _goalFieldBorder(Colors.grey),
  );
}

OutlineInputBorder _goalFieldBorder(Color color) {
  return OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide(color: color),
  );
}
