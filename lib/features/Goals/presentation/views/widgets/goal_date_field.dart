import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';

class GoalDateField extends StatefulWidget {
  const GoalDateField({
    super.key,
    required this.label,
    this.isRequired = false,
    this.firstDate,
    this.onChanged,
  });

  final String label;
  final bool isRequired;
  final DateTime? firstDate;
  final ValueChanged<DateTime>? onChanged;

  @override
  State<GoalDateField> createState() => _GoalDateFieldState();
}

class _GoalDateFieldState extends State<GoalDateField> {
  DateTime? _date;
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: TextFormField(
        readOnly: true,
        controller: _controller,
        validator: widget.isRequired && _date == null
            ? (_) => '${widget.label} is required'
            : null,
        onTap: _pickDate,
        decoration: goalFieldDecoration(widget.label, 'Select date'),
      ),
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final firstDate = widget.firstDate ?? DateTime(2000);
    final date = await showDatePicker(
      context: context,
      initialDate: _date ?? (firstDate.isAfter(now) ? firstDate : now),
      firstDate: firstDate,
      lastDate: DateTime(2100),
    );

    if (date != null && mounted) {
      setState(() => _date = date);
      _controller.text = MaterialLocalizations.of(
        context,
      ).formatMediumDate(date);
      widget.onChanged?.call(date);
    }
  }
}

InputDecoration goalFieldDecoration(String label, String hintText) {
  return InputDecoration(
    labelText: '$label *',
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
