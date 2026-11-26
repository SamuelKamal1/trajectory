import 'package:material_ui/material_ui.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';

class GoalNotes extends StatelessWidget {
  const GoalNotes({super.key, required this.description});

  final String description;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: primaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        description,
        style: Styles.textStyle14(
          context,
        ).copyWith(color: Theme.of(context).colorScheme.onSurface),
      ),
    );
  }
}
