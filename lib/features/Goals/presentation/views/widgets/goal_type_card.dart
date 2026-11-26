import 'package:material_ui/material_ui.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';

class GoalTypeCard extends StatelessWidget {
  const GoalTypeCard({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? primaryColor : Colors.grey[600]!;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = (constraints.maxWidth / 170).clamp(0.8, 1.1).toDouble();

          return AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: EdgeInsets.all(12 * scale),
            decoration: BoxDecoration(
              color: isSelected
                  ? primaryColor.withValues(alpha: 0.1)
                  : Theme.of(context).colorScheme.surface,
              border: Border.all(
                color: isSelected ? primaryColor : Colors.grey[300]!,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Icon(icon, color: color, size: 25 * scale),
                SizedBox(height: 8 * scale),
                Text(
                  title,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Styles.textStyle14(context).copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 14 * scale,
                  ),
                ),
                SizedBox(height: 4 * scale),
                Text(
                  description,
                  textAlign: TextAlign.right,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Styles.textStyle12(
                    context,
                  ).copyWith(fontSize: 12 * scale),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
