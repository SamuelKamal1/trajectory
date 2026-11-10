import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/core/widgets/app_button.dart';
import 'package:trajectory/core/widgets/app_snakbars.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_state.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_state.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/date_section_widget.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/details_header.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/details_summary_box.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_details_banner.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_dialogs.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_note.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_details_header.dart';

class GoalsDetailsBody extends StatelessWidget {
  const GoalsDetailsBody({super.key, this.goalId});

  final String? goalId;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<GoalCubit, GoalState>(
      builder: (context, state) {
        final currentGoal = _findGoal(state.goals);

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
                            BlocBuilder<DailyActionCubit, DailyActionState>(
                              builder: (context, actionState) {
                                return DetailsSummaryBox(
                                  goal: currentGoal,
                                  actions: actionState.actions,
                                );
                              },
                            ),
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
                            if (currentGoal.description?.isNotEmpty ??
                                false) ...[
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
                              onPressedAction: () =>
                                  _deleteGoal(context, currentGoal),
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
      },
    );
  }

  Goal? _findGoal(List<Goal> goals) {
    for (final goal in goals) {
      if (goal.id == goalId) {
        return goal;
      }
    }
    return null;
  }

  Future<void> _deleteGoal(BuildContext context, Goal goal) async {
    final confirmed = await showDeleteGoalDialog(context, goal);
    if (confirmed != true || !context.mounted) {
      return;
    }

    await context.read<GoalCubit>().deleteGoal(goal.id);
    if (!context.mounted) {
      return;
    }
    final state = context.read<GoalCubit>().state;
    if (state.status == GoalStatusState.loaded) {
      Navigator.of(context).pop();
    } else if (state.errorMessage != null) {
      AppSnakbars.showError(context, message: state.errorMessage!);
    }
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
          if (goal.type == GoalType.quantitative)
            TextButton(
              onPressed: () => _updateProgress(context, goal),
              child: Text('Log', style: TextStyle(color: primaryColor)),
            ),
          TextButton(
            onPressed: () => _toggleStatus(context, goal),
            child: Text(
              goal.isCompleted ? 'Reopen' : 'Complete',
              style: TextStyle(color: primaryColor),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _updateProgress(BuildContext context, Goal goal) async {
    final value = await showUpdateProgressDialog(context, goal);
    if (value == null || !context.mounted) {
      return;
    }
    await context.read<GoalCubit>().updateProgress(goal.id, value);
    if (!context.mounted) {
      return;
    }
    final state = context.read<GoalCubit>().state;
    if (state.errorMessage == null) {
      AppSnakbars.showSuccess(
        context,
        message: 'Progress Updated Successfully',
      );
    } else {
      AppSnakbars.showError(context, message: state.errorMessage!);
    }
  }

  Future<void> _toggleStatus(BuildContext context, Goal goal) async {
    final status = goal.isCompleted ? GoalStatus.active : GoalStatus.completed;
    await context.read<GoalCubit>().updateStatus(goal.id, status);
    if (!context.mounted) {
      return;
    }
    final error = context.read<GoalCubit>().state.errorMessage;
    if (error == null) {
      AppSnakbars.showSuccess(
        context,
        message: status == GoalStatus.completed
            ? 'Goal Completed Successfully'
            : 'Goal Reopened Successfully',
      );
    } else {
      AppSnakbars.showError(context, message: error);
    }
  }
}

class _GoalDetailsCard extends StatelessWidget {
  const _GoalDetailsCard({required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final details = goal.type == GoalType.quantitative
        ? [
            _DetailItem(
              icon: Icons.flag_outlined,
              label: 'Target',
              value: '${_formatNumber(goal.targetValue!)} ${goal.unit ?? ''}'
                  .trim(),
            ),
            _DetailItem(
              icon: Icons.trending_up_rounded,
              label: 'Current progress',
              value: '${_formatNumber(goal.currentValue)} ${goal.unit ?? ''}'
                  .trim(),
            ),
            if (goal.deadline != null)
              _DetailItem(
                icon: Icons.event_outlined,
                label: 'Deadline',
                value: _formatDate(goal.deadline!),
              ),
          ]
        : [
            _DetailItem(
              icon: Icons.repeat_rounded,
              label: 'Frequency',
              value: '${goal.frequency} time(s) ${_periodLabel(goal.period!)}',
            ),
            if (goal.durationMinutes != null)
              _DetailItem(
                icon: Icons.timer_outlined,
                label: 'Duration',
                value: '${goal.durationMinutes} minutes',
              ),
            if (goal.endDate != null)
              _DetailItem(
                icon: Icons.event_outlined,
                label: 'End date',
                value: _formatDate(goal.endDate!),
              ),
          ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: primaryColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: primaryColor.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: details
            .map((detail) => _GoalDetailRow(item: detail))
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

class _DetailItem {
  const _DetailItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;
}

class _GoalDetailRow extends StatelessWidget {
  const _GoalDetailRow({required this.item});

  final _DetailItem item;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: primaryColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(item.icon, size: 20, color: primaryColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.label,
                  style: Styles.textStyle12.copyWith(color: Colors.black54),
                ),
                const SizedBox(height: 2),
                Text(
                  item.value,
                  style: Styles.textStyle14.copyWith(color: secondaryColor),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
