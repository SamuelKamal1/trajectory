import 'package:flutter/material.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/core/widgets/app_button.dart';
import 'package:trajectory/core/widgets/app_snakbars.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/add_goal_text_field.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/quantitative_goal_fields.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/recurring_goal_fields.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_type_selector.dart';

Future<void> addGoalBottomSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) {
      var selectedGoalType = GoalType.quantitative;
      final formKey = GlobalKey<FormState>();

      return StatefulBuilder(
        builder: (context, setState) {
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
                key: formKey,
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
                    ),
                    AddGoalTextField(
                      label: 'Notes',
                      hintText: 'Add any notes or description for your goal',
                    ),
                    GoalTypeSelector(
                      selectedType: selectedGoalType,
                      onChanged: (type) {
                        setState(() => selectedGoalType = type);
                      },
                    ),
                    const SizedBox(height: 20),
                    if (selectedGoalType == GoalType.quantitative)
                      const QuantitativeGoalFields()
                    else
                      const RecurringGoalFields(),
                    AppButton(
                      text: 'Add Goal',
                      onPressedAction: () {
                        if (!(formKey.currentState?.validate() ?? false)) {
                          return;
                        }
                        Navigator.of(context).pop();
                        AppSnakbars.showSuccess(
                          context,
                          message: "Goal Added Successfully",
                        );
                      },
                      backgroundColor: primaryColor,
                    ),
                    const SizedBox(height: 8),
                    AppButton(
                      text: 'Discard Goal',
                      onPressedAction: () {
                        Navigator.of(context).pop();
                      },
                      backgroundColor: Colors.red,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}
