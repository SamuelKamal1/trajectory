import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/core/widgets/app_button.dart';
import 'package:trajectory/core/widgets/app_snakbars.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_state.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';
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
                            DetailsSummaryBox(goal: currentGoal),
                            const SizedBox(height: 20),
                            DetailsHeader(
                              icon: Icons.today_rounded,
                              title: "Today's Actions",
                              iconColor: primaryColor,
                            ),
                            const SizedBox(height: 10),
                            BlocBuilder<DailyActionCubit, DailyActionState>(
                              builder: (context, actionState) {
                                return _TodayGoalActions(
                                  goal: currentGoal,
                                  actions: actionState.actions,
                                  isLoading: actionState.isLoading,
                                  errorMessage: actionState.errorMessage,
                                );
                              },
                            ),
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
      context.read<DailyActionCubit>().removeGoal(goal.id);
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

class _TodayGoalActions extends StatelessWidget {
  const _TodayGoalActions({
    required this.goal,
    required this.actions,
    required this.isLoading,
    this.errorMessage,
  });

  final Goal goal;
  final List<DailyAction> actions;
  final bool isLoading;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final todayActions = actions
        .where(
          (action) =>
              action.goalId == goal.id &&
              action.actionDate.year == today.year &&
              action.actionDate.month == today.month &&
              action.actionDate.day == today.day,
        )
        .toList();

    if (isLoading && todayActions.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (errorMessage != null && todayActions.isEmpty) {
      return _TodayActionMessage(text: errorMessage!);
    }
    if (todayActions.isEmpty) {
      return const _TodayActionMessage(text: 'No action planned for today.');
    }

    return Column(
      children: todayActions
          .map((action) => _TodayActionTile(action: action))
          .toList(),
    );
  }
}

class _TodayActionMessage extends StatelessWidget {
  const _TodayActionMessage({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: primaryColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(text, style: Styles.textStyle14),
    );
  }
}

class _TodayActionTile extends StatelessWidget {
  const _TodayActionTile({required this.action});

  final DailyAction action;

  @override
  Widget build(BuildContext context) {
    final isCompleted = action.status == DailyActionStatus.completed;
    final isSkipped = action.status == DailyActionStatus.skipped;
    final canComplete = !isSkipped;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: primaryColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(
            isCompleted ? Icons.check_circle : Icons.play_circle_outline,
            color: isCompleted ? Colors.green : primaryColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${_formatNumber(action.plannedValue)} ${action.unit}',
              style: Styles.textStyle14,
            ),
          ),
          if (canComplete)
            TextButton(
              onPressed: () => _updateAction(
                context,
                undo: isCompleted,
              ),
              child: Text(
                isCompleted ? 'Undo' : 'Complete',
                style: TextStyle(color: primaryColor),
              ),
            ),
          if (!isCompleted && !isSkipped)
            IconButton(
              tooltip: 'Skip action',
              onPressed: () => _skipAction(context),
              icon: const Icon(Icons.skip_next_rounded),
              color: primaryColor,
            ),
        ],
      ),
    );
  }

  Future<void> _updateAction(
    BuildContext context, {
    required bool undo,
  }) async {
    final actionCubit = context.read<DailyActionCubit>();
    if (undo) {
      await actionCubit.undoAction(action.id);
    } else {
      await actionCubit.completeAction(action.id);
    }
    if (context.mounted) {
      await context.read<GoalCubit>().loadGoals();
    }
  }

  Future<void> _skipAction(BuildContext context) async {
    await context.read<DailyActionCubit>().skipAction(action.id);
    if (context.mounted) {
      await context.read<GoalCubit>().loadGoals();
    }
  }

  String _formatNumber(double value) {
    return value.round().toString();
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

  String _formatNumber(double value) => value.round().toString();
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
