import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/core/widgets/app_button.dart';
import 'package:trajectory/core/widgets/tasks_list.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/date_section_widget.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/details_header.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/details_summary_box.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_details_banner.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_note.dart';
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
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      const SizedBox(height: 20),
                      GoalDetailsBanner(),
                      const SizedBox(height: 20),
                      DateSectionWidget(),
                      const SizedBox(height: 20),
                      DetailsSummaryBox(),
                      const SizedBox(height: 20),
                      DetailsHeader(
                        icon: Icons.list,
                        title: 'Tasks',
                        iconColor: primaryColor,
                      ),
                      const SizedBox(height: 10),
                      TasksList(
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: 3,
                      ),
                      const SizedBox(height: 20),
                      DetailsHeader(
                        icon: Icons.notes_rounded,
                        title: 'Notes',
                        iconColor: primaryColor,
                      ),
                      const SizedBox(height: 10),
                      GoalNotes(),
                      const SizedBox(height: 20),
                      DetailsHeader(
                        icon: Icons.warning_rounded,
                        title: 'Danger Zone',
                        iconColor: Colors.red,
                      ),
                      const SizedBox(height: 10),
                      AppButton(
                        text: 'Delete Goal',
                        backgroundColor: Colors.red,
                        onPressedAction: () {
                          // Handle delete goal action
                        },
                      ),
                      const SizedBox(height: 20),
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
