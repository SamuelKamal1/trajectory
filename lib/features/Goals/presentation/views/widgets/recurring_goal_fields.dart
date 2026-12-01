import 'planning_options.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/add_goal_text_field.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_date_field.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/habit_end_mode_field.dart';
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
          label: context.l10n.occurrences,
          hintText: context.l10n.hintOccurrences,
          isRequired: true,
          keyboardType: TextInputType.number,
          controller: viewModel.frequencyController,
          validator: _positiveInteger,
        ),
        DropdownButtonFormField<GoalPeriod>(
          initialValue: viewModel.selectedPeriod,
          decoration: goalFieldDecoration(
            context,
            context.l10n.period,
            context.l10n.selectPeriod,
          ),
          items: GoalPeriod.values
              .map(
                (period) => DropdownMenuItem(
                  value: period,
                  child: Text(_periodLabel(period)),
                ),
              )
              .toList(),
          validator: (value) =>
              value == null ? context.l10n.periodRequired : null,
          onChanged: viewModel.setPeriod,
        ),
        const SizedBox(height: 20),
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            context.l10n.schedule,
            style: TextStyle(color: Colors.grey[700], fontSize: 13),
          ),
        ),
        const SizedBox(height: 8),
        AddGoalTextField(
          label: context.l10n.durationMinutes,
          hintText: context.l10n.hintDurationMinutes,
          isRequired: false,
          keyboardType: TextInputType.number,
          controller: viewModel.durationMinutesController,
          validator: _optionalPositiveInteger,
        ),
        GoalDateField(
          label: context.l10n.startDate,
          isRequired: true,
          selectedDate: viewModel.startDate,
          onChanged: viewModel.setStartDate,
        ),
        HabitEndModeField(
          ongoing: viewModel.endDate == null,
          onChanged: viewModel.setHabitOngoing,
        ),
        if (viewModel.endDate != null)
          GoalDateField(
            label: context.l10n.endDate,
            isRequired: true,
            selectedDate: viewModel.endDate,
            firstDate: viewModel.startDate,
            onChanged: viewModel.setEndDate,
          ),
        PlanningOptions(model: viewModel, quantitative: false),
      ],
    );
  }

  String? _positiveInteger(String? value) {
    final number = int.tryParse(value?.trim() ?? '');
    return number == null || number <= 0 || number > 100
        ? context.l10n.wholeNumberError
        : null;
  }

  String? _optionalPositiveInteger(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }
    final number = int.tryParse(value.trim());
    return number == null || number <= 0 ? context.l10n.wholeNumberError : null;
  }

  String _periodLabel(GoalPeriod period) {
    switch (period) {
      case GoalPeriod.daily:
        return context.l10n.daily;
      case GoalPeriod.weekly:
        return context.l10n.weekly;
      case GoalPeriod.monthly:
        return context.l10n.monthly;
    }
  }
}
