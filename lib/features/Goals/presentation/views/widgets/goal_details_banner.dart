import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/core/widgets/app_banner.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';

class GoalDetailsBanner extends StatelessWidget {
  const GoalDetailsBanner({super.key, required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    return AppBanner(
      icon: goal.type == GoalType.quantitative
          ? Icons.track_changes_rounded
          : Icons.repeat_rounded,
      title: goal.title,
      moreContent: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: primaryColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(5),
        ),
        child: Text(
          goal.type == GoalType.quantitative
              ? context.l10n.quantityGoal
              : context.l10n.recurringHabit,
          style: Styles.textStyle12(
            context,
          ).copyWith(color: Theme.of(context).colorScheme.onSurface),
        ),
      ),
      description: goal.category == null
          ? (goal.description ?? context.l10n.noDescriptionProvided)
          : '${goal.category} • ${goal.description ?? context.l10n.noDescriptionProvided}',
    );
  }
}
