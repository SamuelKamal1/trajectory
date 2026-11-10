import 'package:flutter/material.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/add_goal_text_field.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_date_field.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_form_cubit.dart';

class QuantitativeGoalFields extends StatelessWidget {
  const QuantitativeGoalFields({super.key, required this.viewModel});

  final GoalFormCubit viewModel;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AddGoalTextField(
          label: 'Target Value',
          hintText: 'Enter target value',
          isRequired: true,
          keyboardType: TextInputType.number,
          controller: viewModel.targetValueController,
          validator: (value) => _positiveNumber(value, 'Target value'),
        ),
        AddGoalTextField(
          label: 'Unit',
          hintText: 'Lessons, pages, books...',
          isRequired: true,
          controller: viewModel.unitController,
        ),
        AddGoalTextField(
          label: 'Current Value',
          hintText: 'Enter current value',
          initialValue: '0',
          keyboardType: TextInputType.number,
          controller: viewModel.currentValueController,
          validator: (value) => _currentValue(value, viewModel),
        ),
        GoalDateField(
          label: 'Start Date',
          isRequired: true,
          selectedDate: viewModel.startDate,
          onChanged: viewModel.setStartDate,
        ),
        GoalDateField(
          label: 'Deadline',
          isRequired: true,
          selectedDate: viewModel.deadline,
          firstDate: viewModel.startDate,
          onChanged: viewModel.setDeadline,
        ),
      ],
    );
  }

  String? _positiveNumber(String? value, String label) {
    final number = double.tryParse(value?.trim() ?? '');
    return number == null || number <= 0
        ? '$label must be greater than zero'
        : null;
  }

  String? _nonNegativeNumber(String? value, String label) {
    final number = double.tryParse(value?.trim() ?? '');
    return number == null || number < 0
        ? '$label must be zero or greater'
        : null;
  }

  String? _currentValue(String? value, GoalFormCubit viewModel) {
    final error = _nonNegativeNumber(value, 'Current value');
    if (error != null) {
      return error;
    }
    final current = double.parse(value!.trim());
    final target = double.tryParse(
      viewModel.targetValueController.text.trim(),
    );
    if (target != null && current > target) {
      return 'Current value cannot exceed the target value';
    }
    return null;
  }
}
