import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/action_buttons.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/add_goal_bottom_sheet.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';

class GoalsHeaderText extends StatelessWidget {
  const GoalsHeaderText({super.key, this.onGoalAdded});

  final Future<void> Function(Goal)? onGoalAdded;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          context.l10n.navGoals,
          style: Styles.textStyle26(
            context,
          ).copyWith(color: Theme.of(context).colorScheme.onSurface),
        ),
        ActionButtons(
          icon: Icons.add_rounded,
          onPressedAction: () async {
            final goal = await addGoalBottomSheet(context);
            if (goal != null) {
              await onGoalAdded?.call(goal);
            }
          },
          iconSize: 28,
        ),
      ],
    );
  }
}
