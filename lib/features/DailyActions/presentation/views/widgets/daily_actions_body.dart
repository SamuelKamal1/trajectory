import 'package:trajectory/core/widgets/planning_style.dart';
import 'skip_action_flow.dart';
import 'package:trajectory/core/widgets/planning_notice.dart';
import 'workload_panel.dart';
import 'package:trajectory/core/utils/quantity_display.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/widgets/app_snakbars.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_state.dart';
import 'package:trajectory/features/DailyActions/presentation/views/widgets/daily_actions_header.dart';
import 'package:trajectory/features/DailyActions/presentation/views/widgets/behind_schedule_notice.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_shortfall_card.dart';

class DailyActionsBody extends StatelessWidget {
  const DailyActionsBody({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const DailyActionsHeader(),
            const SizedBox(height: 20),
            BlocBuilder<DailyActionCubit, DailyActionState>(
              builder: (context, state) {
                return Column(
                  children: [
                    _ActionSummary(state: state),
                    const GoalShortfallList(),
                    if (state.unfixableGoalIds.isNotEmpty)
                      PlanningNotice(message: context.l10n.planInfeasible),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            Text(context.l10n.skipPlanHelp, style: Styles.textStyle12(context)),
            const SizedBox(height: 12),
            Expanded(
              child: BlocBuilder<DailyActionCubit, DailyActionState>(
                builder: (context, state) {
                  if (state.isLoading && state.actions.isEmpty) {
                    return Center(
                      child: SizedBox(
                        width: 42,
                        height: 42,
                        child: CircularProgressIndicator(
                          strokeWidth: 4,
                          strokeCap: StrokeCap.round,
                          color: primaryColor,
                          backgroundColor: primaryColor.withValues(alpha: 0.15),
                        ),
                      ),
                    );
                  }
                  if (state.status == DailyActionStatusState.failure &&
                      state.actions.isEmpty) {
                    return _ErrorState(
                      message:
                          state.errorMessage ?? 'Unable to load daily actions.',
                      onRetry: context.read<DailyActionCubit>().loadToday,
                    );
                  }
                  if (state.actions.isEmpty) {
                    return const SingleChildScrollView(
                      child: Column(children: [WorkloadPanel(), _EmptyState()]),
                    );
                  }

                  final today = _calendarDate(DateTime.now());
                  final overdue = state.actions
                      .where(
                        (action) =>
                            action.actionDate.isBefore(today) &&
                            (action.status == DailyActionStatus.planned ||
                                action.status == DailyActionStatus.missed),
                      )
                      .toList();
                  final todayActions = state.actions
                      .where(
                        (action) =>
                            !action.actionDate.isBefore(today) &&
                            (action.status == DailyActionStatus.planned ||
                                action.status == DailyActionStatus.missed),
                      )
                      .toList();
                  // Today's skips stay one tap away for undo; older ones
                  // were already rescheduled and remain in the goal's
                  // history, so listing them here reads as pending work.
                  final skipped = state.actions
                      .where(
                        (a) =>
                            a.status == DailyActionStatus.skipped &&
                            a.actionDate == today,
                      )
                      .toList();
                  final goals = context.read<GoalCubit>().state.goals;

                  int priorityFor(String id) =>
                      goals.where((g) => g.id == id).firstOrNull?.priority ?? 0;
                  todayActions.sort(
                    (a, b) =>
                        priorityFor(a.goalId).compareTo(priorityFor(b.goalId)),
                  );
                  overdue.sort(
                    (a, b) =>
                        priorityFor(a.goalId).compareTo(priorityFor(b.goalId)),
                  );
                  return RefreshIndicator(
                    onRefresh: context.read<DailyActionCubit>().loadToday,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const WorkloadPanel(),
                        BehindScheduleNotice(
                          goals: context.watch<GoalCubit>().state.goals,
                        ),
                        if (overdue.isNotEmpty) ...[
                          _SectionHeading(
                            title: context.l10n.overdue,
                            count: overdue.length,
                            color: Colors.orange.shade800,
                          ),
                          ...overdue.map(
                            (action) => _DailyActionTile(
                              action: action,
                              goal: _goalForAction(goals, action),
                              isOverdue: true,
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        if (state.hasOlderOverdue)
                          Center(
                            child: TextButton.icon(
                              onPressed: context
                                  .read<DailyActionCubit>()
                                  .loadOlderOverdue,
                              icon: Icon(
                                Icons.history_rounded,
                                color: Colors.orange.shade800,
                              ),
                              label: Text(
                                context.l10n.showOlderOverdue,
                                style: Styles.textStyle14(
                                  context,
                                ).copyWith(color: Colors.orange.shade800),
                              ),
                            ),
                          ),
                        if (skipped.isNotEmpty)
                          ExpansionTile(
                            shape: const Border(),
                            collapsedShape: const Border(),
                            title: Text(context.l10n.skippedActions),
                            children: skipped
                                .map(
                                  (a) {
                                    final goal = _goalForAction(goals, a);
                                    // Skip history on a goal that is no longer
                                    // active cannot be restored; offer undo
                                    // only while replanning is possible.
                                    final canUndo =
                                        goal != null &&
                                        goal.status == GoalStatus.active &&
                                        !goal.needsReview;
                                    return ListTile(
                                      title: Text(
                                        goal?.title ?? context.l10n.goalAction,
                                      ),
                                      subtitle: Text(
                                        '${quantityDisplay(context, a.plannedValue, a.unit)} • ${MaterialLocalizations.of(context).formatShortDate(a.actionDate)}',
                                      ),
                                      trailing: canUndo
                                          ? TextButton(
                                              style: TextButton.styleFrom(foregroundColor: PlanningStyle.accent(context)),
                                              onPressed: () => changeActionSkip(
                                                context,
                                                a,
                                                undo: true,
                                              ),
                                              child: Text(context.l10n.undoSkip),
                                            )
                                          : null,
                                    );
                                  },
                                )
                                .toList(),
                          ),
                        _SectionHeading(
                          title: context.l10n.today,
                          count: todayActions.length,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                        if (todayActions.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            child: Text(context.l10n.noActionsToday),
                          )
                        else
                          ...todayActions.map(
                            (action) => _DailyActionTile(
                              action: action,
                              goal: _goalForAction(goals, action),
                              position:
                                  todayActions
                                      .where((a) => a.goalId == action.goalId)
                                      .toList()
                                      .indexWhere((a) => a.id == action.id) +
                                  1,
                              total: todayActions
                                  .where((a) => a.goalId == action.goalId)
                                  .length,
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionSummary extends StatelessWidget {
  const _ActionSummary({required this.state});

  final DailyActionState state;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final todays = state.actions
        .where(
          (a) =>
              a.actionDate == today &&
              a.status != DailyActionStatus.rescheduled,
        )
        .toList();
    final total = todays.length;
    final completed = todays
        .where((a) => a.status == DailyActionStatus.completed)
        .length;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Stack the counter under the title on narrow widths or large
        // text instead of truncating both into uselessness; stacked text
        // wraps rather than ellipsizing.
        final stacked =
            constraints.maxWidth < 240 ||
            MediaQuery.textScalerOf(context).scale(1) > 1.7;
        final title = Text(
          context.l10n.navDailyActions,
          style: Styles.textStyle18(context),
          overflow: stacked ? null : TextOverflow.ellipsis,
        );
        final counter = Text(
          context.l10n.actionsSummary(completed, total),
          style: Styles.textStyle14(context).copyWith(color: primaryColor),
          overflow: stacked ? null : TextOverflow.ellipsis,
        );
        if (stacked) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [title, counter],
          );
        }
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: title),
            const SizedBox(width: 8),
            Flexible(child: counter),
          ],
        );
      },
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.count,
    required this.color,
  });

  final String title;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Text(
            title,
            style: Styles.textStyle14(context).copyWith(color: color),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$count',
              style: Styles.textStyle12(context).copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyActionTile extends StatelessWidget {
  const _DailyActionTile({
    required this.action,
    required this.goal,
    this.position,
    this.total,
    this.isOverdue = false,
  });

  final DailyAction action;
  final Goal? goal;
  final bool isOverdue;
  final int? position;
  final int? total;

  @override
  Widget build(BuildContext context) {
    final isCompleted = action.status == DailyActionStatus.completed;
    final isSkipped = action.status == DailyActionStatus.skipped;
    final canComplete = !isSkipped && !(goal?.needsReview ?? true);
    final statusColor = isOverdue ? Colors.orange.shade800 : primaryColor;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isOverdue
              ? Colors.orange.withValues(alpha: 0.35)
              : Colors.grey.withValues(alpha: 0.15),
        ),
      ),
      margin: const EdgeInsets.only(bottom: 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final avatar = CircleAvatar(
            backgroundColor: statusColor.withValues(alpha: 0.15),
            child: Icon(
              isSkipped
                  ? Icons.remove_circle_outline
                  : isCompleted
                  ? Icons.check
                  : Icons.task_alt,
              color: isSkipped ? Colors.grey : statusColor,
            ),
          );
          final titleText = Text(
            goal?.title ?? context.l10n.goalAction,
            style: Styles.textStyle14(
              context,
            ).copyWith(fontWeight: FontWeight.bold),
          );
          final subtitleText = Text(
            '${quantityDisplay(context, action.plannedValue, action.unit)}'
            '${position == null ? '' : (Localizations.localeOf(context).languageCode == 'ar' ? ' • إجراء $position من $total للهدف النهارده' : ' • action $position of $total for this goal today')}'
            '${isOverdue ? ' • ${context.l10n.overdue}' : ''}'
            '${isCompleted ? ' • ${context.l10n.completed}' : ''}'
            '${isSkipped ? ' • ${context.l10n.skipped}' : ''}',
            style: Styles.textStyle12(context),
          );
          final controls = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildCheckbox(context, canComplete, isCompleted),
              _buildMenu(context, isCompleted, isSkipped),
            ],
          );

          // Reflow to a stacked card at narrow widths or large text:
          // a squeezed ListTile breaks the goal name into 2-3 character
          // columns, which technically avoids overflow but is unusable.
          final stacked =
              constraints.maxWidth < 240 ||
              MediaQuery.textScalerOf(context).scale(1) > 1.7;
          if (stacked) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      avatar,
                      const SizedBox(width: 12),
                      Expanded(child: titleText),
                    ],
                  ),
                  const SizedBox(height: 6),
                  subtitleText,
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: controls,
                  ),
                ],
              ),
            );
          }

          return ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 4,
            ),
            leading: avatar,
            title: titleText,
            subtitle: subtitleText,
            trailing: controls,
          );
        },
      ),
    );
  }

  Widget _buildCheckbox(
    BuildContext context,
    bool canComplete,
    bool isCompleted,
  ) {
    return Checkbox(
      value: isCompleted,
      onChanged: canComplete
          ? (_) async {
              final cubit = context.read<DailyActionCubit>();
              final goalCubit = context.read<GoalCubit>();
              if (isCompleted) {
                await cubit.undoAction(action.id);
              } else {
                await cubit.completeAction(action.id);
              }
              if (context.mounted && cubit.state.errorMessage != null) {
                AppSnakbars.showError(
                  context,
                  message:
                      cubit.state.errorMessage!.contains('legacyCreditUnknown')
                      ? context.l10n.legacyCreditUnknown
                      : context.l10n.planChanged,
                );
              }
              await goalCubit.loadGoals();
            }
          : null,
      shape: const CircleBorder(),
      activeColor: primaryColor,
    );
  }

  Widget _buildMenu(BuildContext context, bool isCompleted, bool isSkipped) {
    return PopupMenuButton<_ActionMenu>(
      enabled: !isCompleted && !isSkipped,
      color: Theme.of(context).colorScheme.surface,
      elevation: 8,
      icon: const Icon(Icons.more_vert_rounded),
      iconColor: primaryColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      padding: EdgeInsets.zero,
      onSelected: (choice) {
        if (choice == _ActionMenu.skip) {
          changeActionSkip(context, action);
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: _ActionMenu.skip,
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              Icon(Icons.skip_next_rounded, color: primaryColor),
              const SizedBox(width: 10),
              Text(
                context.l10n.skipAction,
                style: Styles.textStyle14(
                  context,
                ).copyWith(color: Theme.of(context).colorScheme.onSurface),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

enum _ActionMenu { skip }

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(child: Text(context.l10n.noActionsToday));
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onRetry, child: Text(context.l10n.retry)),
        ],
      ),
    );
  }
}

Goal? _goalForAction(List<Goal> goals, DailyAction action) {
  for (final goal in goals) {
    if (goal.id == action.goalId) {
      return goal;
    }
  }
  return null;
}

DateTime _calendarDate(DateTime value) {
  return DateTime.utc(value.year, value.month, value.day);
}
