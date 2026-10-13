import 'package:flutter/material.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/add_goal_text_field.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_date_field.dart';

class QuantitativeGoalFields extends StatelessWidget {
  const QuantitativeGoalFields({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AddGoalTextField(
          label: 'Target Value',
          hintText: 'Enter target value',
          isRequired: true,
          keyboardType: TextInputType.number,
        ),
        AddGoalTextField(
          label: 'Unit',
          hintText: 'Lessons, pages, books...',
          isRequired: true,
        ),
        AddGoalTextField(
          label: 'Current Value',
          hintText: 'Enter current value',
          initialValue: '0',
          keyboardType: TextInputType.number,
        ),
        const GoalDateField(label: 'Start Date', isRequired: true),
        const GoalDateField(label: 'Deadline', isRequired: true),
      ],
    );
  }
}
