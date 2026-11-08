import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/core/widgets/app_button.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/date_section_widget.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/details_header.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/details_summary_box.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_details_banner.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_note.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_details_header.dart';

class GoalsDetailsBody extends StatelessWidget {
  const GoalsDetailsBody({super.key, this.goal});

  final Goal? goal;

  @override
  Widget build(BuildContext context) {
    final currentGoal = goal;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: padding,
          child: Column(
            children: [
              GoalsDetailsHeader(goal: currentGoal),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      const SizedBox(height: 20),
                      if (currentGoal == null)
                        const _MissingGoalMessage()
                      else ...[
                        GoalDetailsBanner(goal: currentGoal),
                        const SizedBox(height: 20),
                        DateSectionWidget(goal: currentGoal),
                        const SizedBox(height: 20),
                        DetailsSummaryBox(goal: currentGoal),
                        const SizedBox(height: 20),
                        DetailsHeader(
                          icon: Icons.today_rounded,
                          title: "Today's Action",
                          iconColor: primaryColor,
                        ),
                        const SizedBox(height: 10),
                        _GoalActionCard(goal: currentGoal),
                        const SizedBox(height: 20),
                        DetailsHeader(
                          icon: Icons.info_outline_rounded,
                          title: 'Goal Details',
                          iconColor: primaryColor,
                        ),
                        const SizedBox(height: 10),
                        _GoalDetailsCard(goal: currentGoal),
                        if (currentGoal.description?.isNotEmpty ?? false) ...[
                          const SizedBox(height: 20),
                          DetailsHeader(
                            icon: Icons.notes_rounded,
                            title: 'Notes',
                            iconColor: primaryColor,
                          ),
                          const SizedBox(height: 10),
                          GoalNotes(description: currentGoal.description!),
                        ],
                      ],
                      if (currentGoal != null) ...[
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
                      ],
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

class _MissingGoalMessage extends StatelessWidget {
  const _MissingGoalMessage();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 40),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: primaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Icon(Icons.flag_outlined, size: 48, color: primaryColor),
          const SizedBox(height: 16),
          Text(
            'No goal selected',
            style: Styles.textStyle18.copyWith(color: secondaryColor),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Select a goal to view its details.',
            style: Styles.textStyle14.copyWith(
              color: Colors.grey[600],
              fontWeight: FontWeight.normal,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _GoalActionCard extends StatelessWidget {
  const _GoalActionCard({required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final action = goal.type == GoalType.quantitative
        ? 'Log progress in ${goal.unit ?? 'units'}'
        : 'Complete today’s habit session';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: primaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(Icons.play_circle_outline_rounded, color: primaryColor),
          const SizedBox(width: 10),
          Expanded(child: Text(action)),
          TextButton(onPressed: () {}, child: const Text('Log')),
        ],
      ),
    );
  }
}

class _GoalDetailsCard extends StatelessWidget {
  const _GoalDetailsCard({required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final details = goal.type == GoalType.quantitative
        ? [
            'Target: ${_formatNumber(goal.targetValue!)} ${goal.unit ?? ''}',
            'Current: ${_formatNumber(goal.currentValue)} ${goal.unit ?? ''}',
            if (goal.deadline != null)
              'Deadline: ${_formatDate(goal.deadline!)}',
          ]
        : [
            'Frequency: ${goal.frequency} time(s) ${_periodLabel(goal.period!)}',
            if (goal.durationMinutes != null)
              'Duration: ${goal.durationMinutes} minutes',
            if (goal.endDate != null) 'End date: ${_formatDate(goal.endDate!)}',
          ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade200),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: details
            .map(
              (detail) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(detail),
              ),
            )
            .toList(),
      ),
    );
  }

  String _periodLabel(GoalPeriod period) => period.value;

  String _formatDate(DateTime date) => '${date.year}-${date.month}-${date.day}';

  String _formatNumber(double value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toString();
}
