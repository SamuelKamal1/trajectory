import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/core/widgets/app_button.dart';
import 'package:trajectory/core/widgets/app_snakbars.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_form_cubit.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_form_state.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/add_goal_text_field.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_type_selector.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/quantitative_goal_fields.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/recurring_goal_fields.dart';

Future<Goal?> addGoalBottomSheet(BuildContext context) async {
  final goal = await showModalBottomSheet<Goal>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => const _AddGoalSheet(),
  );

  if (context.mounted && goal != null) {
    AppSnakbars.showSuccess(context, message: 'Goal Added Successfully');
  }
  return goal;
}

class _AddGoalSheet extends StatefulWidget {
  const _AddGoalSheet();

  @override
  State<_AddGoalSheet> createState() => _AddGoalSheetState();
}

class _AddGoalSheetState extends State<_AddGoalSheet> {
  final _formKey = GlobalKey<FormState>();
  late final GoalFormCubit _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = GoalFormCubit();
  }

  @override
  void dispose() {
    _viewModel.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<GoalFormCubit, GoalFormState>(
      bloc: _viewModel,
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
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Add Goal',
                    style: Styles.textStyle18.copyWith(color: secondaryColor),
                  ),
                  const SizedBox(height: 20),
                  AddGoalTextField(
                    label: 'Goal Title',
                    hintText: 'Enter goal title',
                    isRequired: true,
                    controller: _viewModel.titleController,
                  ),
                  AddGoalTextField(
                    label: 'Notes',
                    hintText: 'Add any notes or description for your goal',
                    controller: _viewModel.descriptionController,
                  ),
                  AddGoalTextField(
                    label: 'Category',
                    hintText: 'Study, health, work...',
                    controller: _viewModel.categoryController,
                  ),
                  GoalTypeSelector(
                    selectedType: state.type,
                    onChanged: _viewModel.setType,
                  ),
                  const SizedBox(height: 20),
                  if (state.type == GoalType.quantitative)
                    QuantitativeGoalFields(viewModel: _viewModel)
                  else
                    RecurringGoalFields(viewModel: _viewModel),
                  AppButton(
                    text: 'Add Goal',
                    onPressedAction: _submit,
                    backgroundColor: primaryColor,
                  ),
                  const SizedBox(height: 8),
                  AppButton(
                    text: 'Discard Goal',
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

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final goal = _viewModel.createGoal();
    Navigator.of(context).pop(goal);
  }
}
