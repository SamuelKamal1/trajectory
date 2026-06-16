import 'package:flutter/material.dart';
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
        padding: const EdgeInsets.all(3.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(
            filters.length,
            (index) => GoalsFilterButtons(
              buttonText: filters[index],
              isSelected: selectedIndex == index,
              onPressed: () => onSelected(index),
            ),
          ),
        ),
      ),
    );
  }
}
