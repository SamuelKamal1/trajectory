import 'planning_options.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/add_goal_text_field.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_date_field.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_form_cubit.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_form_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/core/utils/styles.dart';

class QuantitativeGoalFields extends StatelessWidget {
  const QuantitativeGoalFields({super.key, required this.viewModel});

  final GoalFormCubit viewModel;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AddGoalTextField(
          label: context.l10n.targetValue,
          hintText: context.l10n.enterTargetValue,
          isRequired: true,
          keyboardType: TextInputType.number,
          controller: viewModel.targetValueController,
          validator: (value) =>
              _positiveNumber(context, value, context.l10n.targetValue),
        ),
        AddGoalTextField(
          label: context.l10n.unit,
          hintText: context.l10n.hintUnit,
          isRequired: true,
          controller: viewModel.unitController,
          bottomPadding: 4,
        ),
        BlocBuilder<GoalFormCubit, GoalFormState>(
          bloc: viewModel,
          buildWhen: (a, b) => a.splitUnits != b.splitUnits,
          builder: (context, state) => Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => viewModel.setSplitUnits(!state.splitUnits),
              child: Row(
                children: [
                  Checkbox(
                    key: const ValueKey('splitUnitsCheckbox'),
                    value: state.splitUnits,
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onChanged: (v) => viewModel.setSplitUnits(v ?? false),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      context.l10n.splitUnitsLabel,
                      style: Styles.textStyle14(
                        context,
                      ).copyWith(fontWeight: FontWeight.w400),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        AddGoalTextField(
          label: context.l10n.currentValue,
          hintText: context.l10n.enterCurrentValue,
          initialValue: '0',
          keyboardType: TextInputType.number,
          controller: viewModel.currentValueController,
          validator: (value) => _currentValue(context, value, viewModel),
        ),
        GoalDateField(
          label: context.l10n.startDate,
          isRequired: true,
          selectedDate: viewModel.startDate,
          onChanged: viewModel.setStartDate,
        ),
        GoalDateField(
          label: context.l10n.deadline,
          isRequired: true,
          selectedDate: viewModel.deadline,
          firstDate: viewModel.startDate,
          onChanged: viewModel.setDeadline,
        ),
        PlanningOptions(model: viewModel, quantitative: true),
      ],
    );
  }

  String? _positiveNumber(BuildContext context, String? value, String label) {
    final number = double.tryParse(value?.trim() ?? '');
    return number == null || !number.isFinite || number <= 0
        ? context.l10n.mustBePositive(label)
        : null;
  }

  String? _nonNegativeNumber(
    BuildContext context,
    String? value,
    String label,
  ) {
    final number = double.tryParse(value?.trim() ?? '');
    return number == null || !number.isFinite || number < 0
        ? context.l10n.mustBeZeroOrMore(label)
        : null;
  }

  String? _currentValue(
    BuildContext context,
    String? value,
    GoalFormCubit viewModel,
  ) {
    final error = _nonNegativeNumber(context, value, context.l10n.currentValue);
    if (error != null) {
      return error;
    }
    final current = double.parse(value!.trim());
    final target = double.tryParse(viewModel.targetValueController.text.trim());
    if (target != null && current > target) {
      return context.l10n.currentExceedsTarget;
    }
    return null;
  }
}
