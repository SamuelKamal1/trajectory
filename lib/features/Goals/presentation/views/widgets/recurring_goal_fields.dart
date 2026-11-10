import 'package:flutter/material.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/add_goal_text_field.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_date_field.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_form_cubit.dart';

class RecurringGoalFields extends StatefulWidget {
  const RecurringGoalFields({super.key, required this.viewModel});

  final GoalFormCubit viewModel;

  @override
  State<RecurringGoalFields> createState() => _RecurringGoalFieldsState();
}

class _RecurringGoalFieldsState extends State<RecurringGoalFields> {
  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    return Column(
      children: [
        AddGoalTextField(
          label: 'Occurrences',
          hintText: 'How many times in each period?',
          isRequired: true,
          keyboardType: TextInputType.number,
          controller: viewModel.frequencyController,
          validator: _positiveInteger,
        ),
        DropdownButtonFormField<GoalPeriod>(
          initialValue: viewModel.selectedPeriod,
          decoration: goalFieldDecoration('Period', 'Select period'),
          items: GoalPeriod.values
              .map(
                (period) => DropdownMenuItem(
                  value: period,
                  child: Text(_periodLabel(period)),
                ),
              )
              .toList(),
          validator: (value) => value == null ? 'Period is required' : null,
          onChanged: viewModel.setPeriod,
        ),
        const SizedBox(height: 20),
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Schedule',
            style: TextStyle(color: Colors.grey[700], fontSize: 13),
          ),
        ),
        const SizedBox(height: 8),
        AddGoalTextField(
          label: 'Duration Minutes',
          hintText: 'Enter duration in minutes',
          isRequired: false,
          keyboardType: TextInputType.number,
          controller: viewModel.durationMinutesController,
          validator: _optionalPositiveInteger,
        ),
        GoalDateField(
          label: 'Start Date',
          isRequired: true,
          selectedDate: viewModel.startDate,
          onChanged: viewModel.setStartDate,
        ),
        GoalDateField(
          label: 'End Date',
          isRequired: true,
          selectedDate: viewModel.endDate,
          firstDate: viewModel.startDate,
          onChanged: viewModel.setEndDate,
        ),
      ],
    );
  }

  String? _positiveInteger(String? value) {
    final number = int.tryParse(value?.trim() ?? '');
    return number == null || number <= 0
        ? 'Value must be a whole number greater than zero'
        : null;
  }

  String? _optionalPositiveInteger(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }
    return _positiveInteger(value);
  }

  String _periodLabel(GoalPeriod period) {
    switch (period) {
      case GoalPeriod.daily:
        return 'Daily';
      case GoalPeriod.weekly:
        return 'Weekly';
      case GoalPeriod.monthly:
        return 'Monthly';
    }
  }
}
