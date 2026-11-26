import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_type_card.dart';

class GoalTypeSelector extends StatelessWidget {
  const GoalTypeSelector({
    super.key,
    required this.selectedType,
    required this.onChanged,
  });

  final GoalType selectedType;
  final ValueChanged<GoalType> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.goalType,
          style: Styles.textStyle14(context).copyWith(color: Colors.grey[700]),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: GoalTypeCard(
                title: context.l10n.quantitative,
                description: context.l10n.quantitativeDesc,
                icon: Icons.menu_book_outlined,
                isSelected: selectedType == GoalType.quantitative,
                onTap: () => onChanged(GoalType.quantitative),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GoalTypeCard(
                title: context.l10n.recurring,
                description: context.l10n.recurringDesc,
                icon: Icons.repeat_rounded,
                isSelected: selectedType == GoalType.recurring,
                onTap: () => onChanged(GoalType.recurring),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
