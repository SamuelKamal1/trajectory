import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/date_section_widget.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/details_summary_box.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_details_banner.dart';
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
              DetailsSummaryBox(),
            ],
          ),
        ),
      ),
    );
  }
}
