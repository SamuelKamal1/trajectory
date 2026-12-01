import 'package:trajectory/features/DailyActions/presentation/views/widgets/behind_schedule_notice.dart';
import 'package:trajectory/features/DailyActions/presentation/views/widgets/skip_action_flow.dart';
import 'package:trajectory/core/widgets/planning_notice.dart';
import 'package:trajectory/core/utils/quantity_display.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/date_format.dart';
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
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_activity_chart.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_details_banner.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_dialogs.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_note.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_shortfall_card.dart';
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
          backgroundColor: Theme.of(context).colorScheme.surface,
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
                            if (currentGoal.type == GoalType.recurring)
                              Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: Text(
                                  context.l10n.mixedProgressNote,
                                  style: Styles.textStyle12(context),
                                ),
                              ),
                            const SizedBox(height: 20),
                            DetailsSummaryBox(goal: currentGoal),
                            const SizedBox(height: 20),
                            DetailsHeader(
                              icon: Icons.today_rounded,
                              title: context.l10n.todaysActions,
                              iconColor: primaryColor,
                            ),
                            const SizedBox(height: 10),
                            BlocBuilder<DailyActionCubit, DailyActionState>(
                              builder: (context, actionState) {
                                final shortfall =
                                    actionState.shortfalls[currentGoal.id];
                                if (actionState.unfixableGoalIds.contains(
                                  currentGoal.id,
                                )) {
                                  return PlanningNotice(
                                    message: context.l10n.planInfeasible,
                                  );
                                }
                                return Column(
                                  children: [
                                    if (shortfall != null &&
                                        currentGoal.status == GoalStatus.active)
                                      GoalShortfallCard(
                                        goal: currentGoal,
                                        shortfall: shortfall,
                                        showTitle: false,
                                      ),
                                    BehindScheduleNotice(
                                      goals: [currentGoal],
                                      plan: actionState,
                                      expiredOnly: true,
                                    ),
                                    _TodayGoalActions(
                                      goal: currentGoal,
                                      actions: actionState.actions,
                                      isLoading: actionState.isLoading,
                                      errorMessage: actionState.errorMessage,
                                    ),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 20),
                            if (scheduleWarnings(
                              [currentGoal],
                              DateTime.now(),
                              context.watch<DailyActionCubit>().state,
                              expiredOnly: true,
                            ).isEmpty)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: Text(
                                  currentGoal.type == GoalType.quantitative
                                      ? '${currentGoal.dailyCap != null || currentGoal.availableWeekdays.isNotEmpty ? context.l10n.capacityScope : context.l10n.planningLimits} ${context.l10n.rescheduledWork}'
                                      : context.l10n.recurringScheduleNote,
                                  style: Styles.textStyle12(context),
                                ),
                              ),
                            DetailsHeader(
                              icon: Icons.info_outline_rounded,
                              title: context.l10n.goalDetails,
                              iconColor: primaryColor,
                            ),
                            const SizedBox(height: 10),
                            _GoalDetailsCard(goal: currentGoal),
                            if (currentGoal.description?.isNotEmpty ??
                                false) ...[
                              const SizedBox(height: 20),
                              DetailsHeader(
                                icon: Icons.notes_rounded,
                                title: context.l10n.notes,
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
                              title: context.l10n.dangerZone,
                              iconColor: Colors.red,
                            ),
                            const SizedBox(height: 10),
                            AppButton(
                              text: context.l10n.deleteGoal,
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
            context.l10n.noGoalSelected,
            style: Styles.textStyle18(
              context,
            ).copyWith(color: Theme.of(context).colorScheme.onSurface),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            context.l10n.selectGoalToView,
            style: Styles.textStyle14(context).copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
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
    // Action dates are stored as UTC calendar dates, so compare against the
    // UTC calendar date of now rather than the local clock's date fields.
    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    if (goal.needsReview) {
      return _TodayActionMessage(text: context.l10n.progressNeedsReview);
    }
    final todayRows = actions
        .where(
          (action) =>
              action.goalId == goal.id &&
              action.actionDate.year == today.year &&
              action.actionDate.month == today.month &&
              action.actionDate.day == today.day,
        )
        .toList();
    // Rescheduled rows are history (same rule as Daily Actions): listing
    // them would show work that can no longer be completed.
    final todayActions = todayRows
        .where((a) => a.status != DailyActionStatus.rescheduled)
        .toList();
    final movedAmount = goal.type == GoalType.quantitative
        ? todayRows
              .where((a) => a.status == DailyActionStatus.rescheduled)
              .fold<double>(0, (sum, a) => sum + a.plannedValue)
        : 0.0;
    final movedNote = movedAmount > 0
        ? Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              context.l10n.movedOffTodayNote(
                goal.unit ?? '',
                movedAmount.toStringAsFixed(
                  movedAmount == movedAmount.roundToDouble() ? 0 : 1,
                ),
              ),
              style: Styles.textStyle12(context),
            ),
          )
        : null;

    if (isLoading && todayActions.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (errorMessage != null && todayActions.isEmpty) {
      return _TodayActionMessage(text: errorMessage!);
    }
    if (todayActions.isEmpty) {
      return Column(
        children: [
          if (movedNote != null) movedNote,
          _TodayActionMessage(text: context.l10n.noActionPlannedToday),
        ],
      );
    }

    return Column(
      children: [
        if (movedNote != null) movedNote,
        ...todayActions.map((action) => _TodayActionTile(action: action)),
      ],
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
      child: Text(text, style: Styles.textStyle14(context)),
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
    final goal = context
        .read<GoalCubit>()
        .state
        .goals
        .where((g) => g.id == action.goalId)
        .firstOrNull;
    final canComplete =
        !isSkipped &&
        !(goal?.needsReview ?? true) &&
        (goal?.status == GoalStatus.active ||
            (isCompleted && goal?.status == GoalStatus.completed));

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
              quantityDisplay(context, action.plannedValue, action.unit),
              style: Styles.textStyle14(context),
            ),
          ),
          if (isSkipped)
            TextButton(
              onPressed: () => changeActionSkip(context, action, undo: true),
              child: Text(context.l10n.undoSkip),
            ),
          if (canComplete)
            TextButton(
              onPressed: () => _updateAction(context, undo: isCompleted),
              child: Text(
                isCompleted ? context.l10n.undo : context.l10n.complete,
                style: TextStyle(color: primaryColor),
              ),
            ),
          if (canComplete && !isCompleted)
            IconButton(
              tooltip: context.l10n.skipAction,
              onPressed: () => _skipAction(context),
              icon: const Icon(Icons.skip_next_rounded),
              color: primaryColor,
            ),
        ],
      ),
    );
  }

  Future<void> _updateAction(BuildContext context, {required bool undo}) async {
    final actionCubit = context.read<DailyActionCubit>();
    if (undo) {
      await actionCubit.undoAction(action.id);
    } else {
      await actionCubit.completeAction(action.id);
    }
    if (context.mounted) {
      final error = actionCubit.state.errorMessage;
      if (error != null) {
        AppSnakbars.showError(
          context,
          message: error.contains('legacyCreditUnknown')
              ? context.l10n.legacyCreditUnknown
              : context.l10n.planChanged,
        );
      }
      await context.read<GoalCubit>().loadGoals();
    }
  }

  Future<void> _skipAction(BuildContext context) async {
    await changeActionSkip(context, action);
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
              label: context.l10n.target,
              value: quantityDisplay(
                context,
                goal.targetValue!,
                goal.unit ?? '',
              ),
            ),
            _DetailItem(
              icon: Icons.trending_up_rounded,
              label: context.l10n.currentProgress,
              value: goal.needsReview
                  ? context.l10n.needsReview
                  : quantityDisplay(
                      context,
                      goal.currentValue,
                      goal.unit ?? '',
                    ),
            ),
            if (goal.deadline != null)
              _DetailItem(
                icon: Icons.event_outlined,
                label: context.l10n.deadline,
                value: _formatDate(context, goal.deadline!),
              ),
          ]
        : [
            _DetailItem(
              icon: Icons.repeat_rounded,
              label: context.l10n.frequency,
              value:
                  '${goal.frequency} / ${periodLabel(context, goal.period!.value)}',
            ),
            if (goal.durationMinutes != null)
              _DetailItem(
                icon: Icons.timer_outlined,
                label: context.l10n.duration,
                value:
                    '${goal.durationMinutes} ${Localizations.localeOf(context).languageCode == 'ar' ? 'دقيقة' : 'minutes'}',
              ),
            _DetailItem(
              icon: Icons.event_outlined,
              label: context.l10n.endDate,
              value: goal.endDate == null
                  ? context.l10n.ongoing
                  : _formatDate(context, goal.endDate!),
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
        children: [
          ...details.map((detail) => _GoalDetailRow(item: detail)),
          if (goal.type == GoalType.quantitative && !goal.needsReview)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                context.l10n.forecastCaveat,
                style: Styles.textStyle12(context),
              ),
            ),
          if (goal.type == GoalType.quantitative && !goal.needsReview)
            _GoalStatsRows(goal: goal),
          const SizedBox(height: 10),
          _GoalActivitySection(goal: goal),
        ],
      ),
    );
  }

  String _formatDate(BuildContext context, DateTime date) => formatShortDate(
    date,
    locale: Localizations.localeOf(context).languageCode,
  );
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
                  style: Styles.textStyle12(
                    context,
                  ).copyWith(color: Theme.of(context).colorScheme.onSurface),
                ),
                const SizedBox(height: 2),
                Text(
                  item.value,
                  style: Styles.textStyle14(
                    context,
                  ).copyWith(color: Theme.of(context).colorScheme.onSurface),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Required pace, forecast, and day counts for a quantitative goal.
class _GoalActivitySection extends StatelessWidget {
  const _GoalActivitySection({required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<DayActivity>>(
      future: context.read<DailyActionCubit>().loadRecentActivity(goal),
      builder: (context, snapshot) {
        final days = snapshot.data;
        if (days == null || days.every((day) => day.planned == 0)) {
          return const SizedBox.shrink();
        }
        return GoalActivityChart(days: days);
      },
    );
  }
}

class _GoalStatsRows extends StatelessWidget {
  const _GoalStatsRows({required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<GoalStats?>(
      future: context.read<DailyActionCubit>().loadGoalStats(goal),
      builder: (context, snapshot) {
        final stats = snapshot.data;
        if (stats == null) {
          return const SizedBox.shrink();
        }
        final unit = goal.unit ?? '';
        return Column(
          children: [
            _GoalDetailRow(
              item: _DetailItem(
                icon: Icons.speed_rounded,
                label: context.l10n.requiredDailyPace,
                value:
                    '${quantityDisplay(context, stats.requiredDailyPace, unit)}/${context.l10n.daily}',
              ),
            ),
            _GoalDetailRow(
              item: _DetailItem(
                icon: Icons.event_available_outlined,
                label: context.l10n.forecastedCompletion,
                value: stats.forecastedCompletion == null
                    ? context.l10n.notEnoughProgress
                    : formatShortDate(
                        stats.forecastedCompletion!,
                        locale: Localizations.localeOf(context).languageCode,
                      ),
              ),
            ),
            _GoalDetailRow(
              item: _DetailItem(
                icon: Icons.check_circle_outline_rounded,
                label: context.l10n.completedDays,
                value: '${stats.completedDays}',
              ),
            ),
            _GoalDetailRow(
              item: _DetailItem(
                icon: Icons.error_outline_rounded,
                label: context.l10n.missedDays,
                value: '${stats.missedDays}',
              ),
            ),
          ],
        );
      },
    );
  }
}
