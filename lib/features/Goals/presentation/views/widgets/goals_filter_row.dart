import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_filter_buttons.dart';

class GoalsFilterRow extends StatelessWidget {
  const GoalsFilterRow({
    super.key,
    required this.filters,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> filters;
  final int selectedIndex;
  final void Function(int) onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
        borderRadius: BorderRadius.circular(10),
      ),
      margin: const EdgeInsets.only(top: 20),
      child: Padding(
        padding: const EdgeInsets.all(1.0),
        // Fit all chips in the row when they fit at full text size, so the
        // last filter (Completed) is never clipped. Only fall back to
        // scrolling when the labels genuinely cannot fit (narrow screens,
        // large text scale).
        child: LayoutBuilder(
          builder: (context, constraints) {
            final style = Styles.textStyle12(context);
            final scaler = MediaQuery.textScalerOf(context);
            final direction = Directionality.of(context);
            var totalWidth = 0.0;
            for (final label in filters) {
              final painter = TextPainter(
                text: TextSpan(text: label, style: style),
                maxLines: 1,
                textDirection: direction,
                textScaler: scaler,
              )..layout();
              totalWidth +=
                  painter.width + GoalsFilterButtons.horizontalPadding * 2;
            }
            final chips = List.generate(
              filters.length,
              (index) => GoalsFilterButtons(
                buttonText: filters[index],
                isSelected: selectedIndex == index,
                onPressed: () => onSelected(index),
              ),
            );
            if (totalWidth <= constraints.maxWidth) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: chips,
              );
            }
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: chips),
            );
          },
        ),
      ),
    );
  }
}
