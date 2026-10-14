import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/core/widgets/summary_box_widget.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_summary_cards.dart';

class DetailsSummaryBox extends StatelessWidget {
  const DetailsSummaryBox({super.key});

  @override
  Widget build(BuildContext context) {
    return SummaryBox(
      showSpacer: false,
      content: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Current Progress',
              style: Styles.textStyle16.copyWith(
                color: secondaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            Row(
              children: [
                Text(
                  '70',
                  style: Styles.textStyle26.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 24,
                  ),
                ),
                Text(' / ', style: Styles.textStyle18),
                Text('100', style: Styles.textStyle18),
              ],
            ),
          ],
        ),
      ),
      bottomContent: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(
          children: [
            Expanded(child: GoalSummaryCards(title: 'Done')),
            const SizedBox(width: 10),
            Expanded(child: GoalSummaryCards(title: 'Total')),
            const SizedBox(width: 10),
            Expanded(child: GoalSummaryCards(title: 'Open')),
          ],
        ),
      ),
    );
  }
}
