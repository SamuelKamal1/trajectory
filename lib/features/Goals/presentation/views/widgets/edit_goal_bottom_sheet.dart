import 'package:flutter/material.dart';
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
    backgroundColor: Colors.white,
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
                    'Edit Goal',
                    style: Styles.textStyle18.copyWith(color: secondaryColor),
                  ),
                  const SizedBox(height: 20),
                  AddGoalTextField(
                    label: 'Goal Title',
                    hintText: 'Enter goal title',
                    isRequired: true,
                    controller: viewModel.titleController,
                  ),
                  AddGoalTextField(
                    label: 'Notes',
                    hintText: 'Add any notes or description for your goal',
                    controller: viewModel.descriptionController,
                  ),
                  AddGoalTextField(
                    label: 'Category',
                    hintText: 'Study, health, work...',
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
                    text: 'Save Changes',
                    onPressedAction: () {
                      if (!(viewModel.formKey.currentState?.validate() ??
                          false)) {
                        return;
                      }
                      Navigator.of(context).pop(viewModel.createGoal());
                    },
                    backgroundColor: primaryColor,
                  ),
                  const SizedBox(height: 8),
                  AppButton(
                    text: 'Cancel',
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
