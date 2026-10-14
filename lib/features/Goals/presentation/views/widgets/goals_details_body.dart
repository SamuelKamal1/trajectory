import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/core/widgets/summary_box_widget.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/date_section_widget.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_details_banner.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_summary_cards.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_details_header.dart';

class GoalsDetailsBody extends StatelessWidget {
  const GoalsDetailsBody({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: padding,
          child: Column(
            children: [
              GoalsDetailsHeader(),
              const SizedBox(height: 20),
              GoalDetailsBanner(),
              const SizedBox(height: 20),
              DateSectionWidget(),
              const SizedBox(height: 20),
              SummaryBox(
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}
