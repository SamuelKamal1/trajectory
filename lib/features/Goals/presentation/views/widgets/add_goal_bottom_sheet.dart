import 'plan_recovery_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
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
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => const _AddGoalSheet(),
  );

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
                    context.l10n.addGoal,
                    style: Styles.textStyle18(
                      context,
                    ).copyWith(color: Theme.of(context).colorScheme.onSurface),
                  ),
                  const SizedBox(height: 20),
                  AddGoalTextField(
                    label: context.l10n.goalTitleLabel,
                    hintText: context.l10n.hintGoalTitle,
                    isRequired: true,
                    controller: _viewModel.titleController,
                  ),
                  AddGoalTextField(
                    label: context.l10n.notes,
                    hintText: context.l10n.hintNotes,
                    controller: _viewModel.descriptionController,
                  ),
                  AddGoalTextField(
                    label: context.l10n.category,
                    hintText: context.l10n.hintCategory,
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
                    text: context.l10n.addGoal,
                    onPressedAction: _submit,
                    backgroundColor: primaryColor,
                  ),
                  const SizedBox(height: 8),
                  AppButton(
                    text: context.l10n.discardGoal,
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

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    try {
      final goal = _viewModel.createGoal();
      _viewModel.validatePlan(goal);
      Navigator.of(context).pop(goal);
    } catch (error) {
      if (error.toString().contains('planInfeasible')) {
        await showPlanRecovery(context, _viewModel);
        return;
      }
      AppSnakbars.showError(
        context,
        message: error.toString().contains('planInfeasible')
            ? context.l10n.planInfeasible
            : context.l10n.planChanged,
      );
    }
  }
}
