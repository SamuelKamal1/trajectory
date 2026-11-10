import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_state.dart';
import 'package:trajectory/features/DailyActions/presentation/views/widgets/daily_actions_header.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';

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
                return _ActionSummary(state: state);
              },
            ),
            const SizedBox(height: 20),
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
                    return const _EmptyState();
                  }

                  final today = _calendarDate(DateTime.now());
                  final overdue = state.actions
                      .where((action) => action.actionDate.isBefore(today))
                      .toList();
                  final todayActions = state.actions
                      .where((action) => !action.actionDate.isBefore(today))
                      .toList();
                  final goals = context.read<GoalCubit>().state.goals;

                  return RefreshIndicator(
                    onRefresh: context.read<DailyActionCubit>().loadToday,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        if (overdue.isNotEmpty) ...[
                          _SectionHeading(
                            title: 'Overdue',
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
                        _SectionHeading(
                          title: 'Today',
                          count: todayActions.length,
                          color: secondaryColor,
                        ),
                        if (todayActions.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 24),
                            child: Text('No actions planned for today.'),
                          )
                        else
                          ...todayActions.map(
                            (action) => _DailyActionTile(
                              action: action,
                              goal: _goalForAction(goals, action),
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
    final total = state.actions.length;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            'Daily Actions',
            style: Styles.textStyle18,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            '${state.completedCount} of $total complete',
            style: Styles.textStyle14.copyWith(color: primaryColor),
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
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
          Text(title, style: Styles.textStyle14.copyWith(color: color)),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$count',
              style: Styles.textStyle12.copyWith(color: color),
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
    this.isOverdue = false,
  });

  final DailyAction action;
  final Goal? goal;
  final bool isOverdue;

  @override
  Widget build(BuildContext context) {
    final isCompleted = action.status == DailyActionStatus.completed;
    final isSkipped = action.status == DailyActionStatus.skipped;
    final canComplete = !isSkipped;
    final statusColor = isOverdue ? Colors.orange.shade800 : primaryColor;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isOverdue
              ? Colors.orange.withValues(alpha: 0.35)
              : Colors.grey.withValues(alpha: 0.15),
        ),
      ),
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: CircleAvatar(
          backgroundColor: statusColor.withValues(alpha: 0.15),
          child: Icon(
            isSkipped
                ? Icons.remove_circle_outline
                : isCompleted
                ? Icons.check
                : Icons.task_alt,
            color: isSkipped ? Colors.grey : statusColor,
          ),
        ),
        title: Text(
          goal?.title ?? 'Goal action',
          style: Styles.textStyle14.copyWith(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${_formatValue(action.plannedValue)} ${action.unit}'
          '${isOverdue ? ' • Overdue' : ''}'
          '${isCompleted ? ' • Completed' : ''}'
          '${isSkipped ? ' • Skipped' : ''}',
          style: Styles.textStyle12,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Checkbox(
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
                      await goalCubit.loadGoals();
                    }
                  : null,
              shape: const CircleBorder(),
              activeColor: primaryColor,
            ),
            PopupMenuButton<_ActionMenu>(
              enabled: !isCompleted && !isSkipped,
              color: Colors.white,
              elevation: 8,
              icon: const Icon(Icons.more_vert_rounded),
              iconColor: primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: EdgeInsets.zero,
              onSelected: (choice) {
                if (choice == _ActionMenu.skip) {
                  final actionCubit = context.read<DailyActionCubit>();
                  final goalCubit = context.read<GoalCubit>();
                  actionCubit
                      .skipAction(action.id)
                      .then((_) => goalCubit.loadGoals());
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
                        'Skip action',
                        style: Styles.textStyle14.copyWith(
                          color: secondaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

enum _ActionMenu { skip }

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('No actions planned for today.'));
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
          OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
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

String _formatValue(double value) {
  return value.round().toString();
}
