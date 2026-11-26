import 'plan_recovery_dialog.dart';
import 'package:trajectory/core/widgets/app_snakbars.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/core/widgets/app_button.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_form_cubit.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_form_state.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/add_goal_text_field.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_type_selector.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/quantitative_goal_fields.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/recurring_goal_fields.dart';

Future<Goal?> editGoalBottomSheet(BuildContext context, Goal goal) async {
  final viewModel = GoalFormCubit(initialGoal: goal);
  final updatedGoal = await showModalBottomSheet<Goal>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => _EditGoalSheet(viewModel: viewModel),
  );
  await WidgetsBinding.instance.endOfFrame;
  await viewModel.close();
  return updatedGoal;
}

class _EditGoalSheet extends StatelessWidget {
  const _EditGoalSheet({required this.viewModel});

  final GoalFormCubit viewModel;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<GoalFormCubit, GoalFormState>(
      bloc: viewModel,
      builder: (context, state) {
        final mediaQuery = MediaQuery.of(context);
        final horizontalPadding = mediaQuery.size.width < 600 ? 20.0 : 32.0;

        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              20,
              horizontalPadding,
              20 + mediaQuery.viewInsets.bottom,
            ),
            child: Form(
              key: viewModel.formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.editGoal,
                    style: Styles.textStyle18(
                      context,
                    ).copyWith(color: Theme.of(context).colorScheme.onSurface),
                  ),
                  const SizedBox(height: 20),
                  AddGoalTextField(
                    label: context.l10n.goalTitleLabel,
                    hintText: context.l10n.hintGoalTitle,
                    isRequired: true,
                    controller: viewModel.titleController,
                  ),
                  AddGoalTextField(
                    label: context.l10n.notes,
                    hintText: context.l10n.hintNotes,
                    controller: viewModel.descriptionController,
                  ),
                  AddGoalTextField(
                    label: context.l10n.category,
                    hintText: context.l10n.hintCategory,
                    controller: viewModel.categoryController,
                  ),
                  GoalTypeSelector(
                    selectedType: state.type,
                    onChanged: viewModel.setType,
                  ),
                  const SizedBox(height: 20),
                  if (state.type == GoalType.quantitative)
                    QuantitativeGoalFields(viewModel: viewModel)
                  else
                    RecurringGoalFields(viewModel: viewModel),
                  AppButton(
                    text: context.l10n.saveChanges,
                    onPressedAction: () async {
                      if (!(viewModel.formKey.currentState?.validate() ??
                          false)) {
                        return;
                      }
                      try {
                        final goal = viewModel.createGoal();
                        viewModel.validatePlan(goal);
                        Navigator.of(context).pop(goal);
                      } catch (error) {
                        if (error.toString().contains('planInfeasible')) {
                          await showPlanRecovery(context, viewModel);
                          return;
                        }
                        AppSnakbars.showError(
                          context,
                          message: error.toString().contains('planInfeasible')
                              ? context.l10n.planInfeasible
                              : context.l10n.planChanged,
                        );
                      }
                    },
                    backgroundColor: primaryColor,
                  ),
                  const SizedBox(height: 8),
                  AppButton(
                    text: context.l10n.cancel,
                    onPressedAction: () => Navigator.of(context).pop(),
                    backgroundColor: Colors.red,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
