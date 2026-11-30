import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:trajectory/core/widgets/planning_style.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_state.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';

/// Shows a one-time congratulations dialog when a goal transitions to
/// completed, offering to keep it as done or delete it.
/// Primed with the statuses already loaded when it mounts, so goals that
/// were completed before the app opened do not retrigger it.
class GoalCompletionListener extends StatefulWidget {
  const GoalCompletionListener({super.key, required this.child});

  final Widget child;

  @override
  State<GoalCompletionListener> createState() =>
      _GoalCompletionListenerState();
}

class _GoalCompletionListenerState extends State<GoalCompletionListener> {
  static GoalCubit? _findGoalCubit(BuildContext context) {
    try {
      return context.read<GoalCubit>();
    } catch (_) {
      return null;
    }
  }

  final Map<String, GoalStatus> _seenStatuses = {};

  @override
  void initState() {
    super.initState();
    final goals = _findGoalCubit(context);
    if (goals == null) return;
    for (final goal in goals.state.goals) {
      _seenStatuses[goal.id] = goal.status;
    }
  }

  void _onGoalsChanged(BuildContext context, GoalState state) {
    Goal? newlyCompleted;
    for (final goal in state.goals) {
      final before = _seenStatuses[goal.id];
      if (before != null &&
          before != GoalStatus.completed &&
          goal.status == GoalStatus.completed) {
        newlyCompleted = goal;
      }
    }
    _seenStatuses
      ..clear()
      ..addEntries(state.goals.map((g) => MapEntry(g.id, g.status)));
    if (newlyCompleted != null) {
      _showCompletionDialog(context, newlyCompleted);
    }
  }

  void _showCompletionDialog(BuildContext context, Goal goal) {
    final l = context.l10n;
    final goals = context.read<GoalCubit>();
    unawaited(
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Theme.of(ctx).colorScheme.surface,
          shape: PlanningStyle.shape(ctx),
          title: Text(l.goalCompletedTitle),
          content: Text(l.goalCompletedMessage(goal.title)),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _confirmDelete(context, goals, goal);
              },
              child: Text(
                l.deleteGoal,
                style: TextStyle(color: Theme.of(ctx).colorScheme.error),
              ),
            ),
            FilledButton(
              style: PlanningStyle.button(ctx),
              onPressed: () => Navigator.pop(ctx),
              child: Text(l.goalCompletedKeep),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, GoalCubit goals, Goal goal) {
    final l = context.l10n;
    unawaited(
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Theme.of(ctx).colorScheme.surface,
          shape: PlanningStyle.shape(ctx),
          title: Text(l.deleteGoal),
          content: Text(l.goalCompletedDeleteConfirm(goal.title)),
          actions: [
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: PlanningStyle.accent(ctx),
              ),
              onPressed: () => Navigator.pop(ctx),
              child: Text(l.cancel),
            ),
            FilledButton(
              style: PlanningStyle.button(ctx),
              onPressed: () async {
                final actions = context.read<DailyActionCubit>();
                Navigator.pop(ctx);
                await goals.deleteGoal(goal.id);
                if (goals.state.errorMessage == null &&
                    !goals.state.goals.any((g) => g.id == goal.id)) {
                  actions.removeGoal(goal.id);
                }
              },
              child: Text(l.deleteGoal),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Trees without a GoalCubit (for example pre-auth or partial shells)
    // simply get no completion dialog.
    if (_findGoalCubit(context) == null) return widget.child;
    return BlocListener<GoalCubit, GoalState>(
      listener: _onGoalsChanged,
      child: widget.child,
    );
  }
}
