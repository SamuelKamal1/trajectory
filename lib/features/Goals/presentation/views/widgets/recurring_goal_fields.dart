import 'package:flutter/material.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/add_goal_text_field.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_date_field.dart';

const _periods = ['One day', 'Two days', 'Three days', 'One week'];

class RecurringGoalFields extends StatefulWidget {
  const RecurringGoalFields({super.key});

  @override
  State<RecurringGoalFields> createState() => _RecurringGoalFieldsState();
}

class _RecurringGoalFieldsState extends State<RecurringGoalFields> {
  String? _period;
  DateTime? _startDate;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AddGoalTextField(
          label: 'Frequency',
          hintText: 'Enter frequency',
          isRequired: true,
          keyboardType: TextInputType.number,
        ),
        DropdownButtonFormField<String>(
          initialValue: _period,
          decoration: goalFieldDecoration('Period', 'Select period'),
          items: _periods
              .map(
                (period) =>
                    DropdownMenuItem(value: period, child: Text(period)),
              )
              .toList(),
          validator: (value) => value == null ? 'Period is required' : null,
          onChanged: (value) => setState(() => _period = value),
        ),
        const SizedBox(height: 20),
        AddGoalTextField(
          label: 'Duration Minutes',
          hintText: 'Enter duration in minutes',
          isRequired: true,
          keyboardType: TextInputType.number,
        ),
        GoalDateField(
          label: 'Start Date',
          isRequired: true,
          onChanged: (date) => setState(() => _startDate = date),
        ),
        GoalDateField(
          label: 'End Date',
          isRequired: true,
          firstDate: _startDate,
        ),
      ],
    );
  }
}
