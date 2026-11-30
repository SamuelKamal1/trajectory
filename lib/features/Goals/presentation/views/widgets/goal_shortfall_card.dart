import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:trajectory/core/utils/date_format.dart';
import 'package:trajectory/core/utils/number_format.dart';
import 'package:trajectory/core/widgets/app_snakbars.dart';
import 'package:trajectory/core/widgets/planning_style.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_state.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_state.dart';

/// Tells the user a goal no longer fits its deadline and daily limit and
/// offers the two smallest fixes: a later deadline or a higher daily limit.
class GoalShortfallCard extends StatelessWidget {
  const GoalShortfallCard({
    super.key,
    required this.goal,
    required this.shortfall,
    this.showTitle = true,
  });

  final Goal goal;
  final PlanShortfall shortfall;

  /// Lists of several goals name each goal; the goal's own page does not.
  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    final accent = PlanningStyle.accent(context);
    final scheme = Theme.of(context).colorScheme;
    final locale = Localizations.localeOf(context).languageCode;
    final deadline = shortfall.suggestedDeadline;
    final cap = shortfall.suggestedDailyCap;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: .07),
        border: Border.fromBorderSide(PlanningStyle.border(context)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.event_busy_outlined, size: 22, color: accent),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  showTitle
                      ? '${goal.title}: ${context.l10n.goalDoesNotFitTitle}'
                      : context.l10n.goalDoesNotFitTitle,
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            shortfall.dailyCap == null
                ? context.l10n.quantityPlanInfeasible
                : context.l10n.goalDoesNotFitBody(
                    formatQuantity(shortfall.unplacedAmount.ceilToDouble()),
                    goal.unit ?? '',
                    formatQuantity(shortfall.dailyCap!),
                  ),
            style: TextStyle(color: scheme.onSurface, height: 1.5),
          ),
          if (deadline != null || cap != null) const SizedBox(height: 12),
          if (deadline != null)
            _FixButton(
              label: context.l10n.extendDeadlineTo(
                formatShortDate(deadline, locale: locale),
              ),
              icon: Icons.event_available_outlined,
              onPressed: () =>
                  _apply(context, goal.copyWith(deadline: deadline)),
            ),
          if (deadline != null && cap != null) const SizedBox(height: 8),
          if (cap != null)
            _FixButton(
              label: context.l10n.raiseLimitTo(formatQuantity(cap)),
              icon: Icons.speed_outlined,
              onPressed: () => _apply(context, goal.copyWith(dailyCap: cap)),
            ),
        ],
      ),
    );
  }

  Future<void> _apply(BuildContext context, Goal updated) async {
    final goals = context.read<GoalCubit>();
    final actions = context.read<DailyActionCubit>();
    await goals.updateGoal(updated);
    final error = goals.state.errorMessage;
    if (error != null) {
      if (context.mounted) {
        AppSnakbars.showError(
          context, message: context.l10n.quantityPlanInfeasible,
        );
      }
      return;
    }
    final saved = goals.state.goals.firstWhere(
      (g) => g.id == updated.id,
      orElse: () => updated,
    );
    await actions.recalculateGoal(saved);
    if (context.mounted) {
      AppSnakbars.showSuccess(context, message: context.l10n.goalFixApplied);
    }
  }
}

class _FixButton extends StatelessWidget {
  const _FixButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: PlanningStyle.accent(context),
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}

/// One card per active goal that does not fit, for the Daily Actions screen.
class GoalShortfallList extends StatelessWidget {
  const GoalShortfallList({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DailyActionCubit, DailyActionState>(
      buildWhen: (a, b) => a.shortfalls != b.shortfalls,
      builder: (context, actionState) {
        if (actionState.shortfalls.isEmpty) return const SizedBox.shrink();
        return BlocBuilder<GoalCubit, GoalState>(
          builder: (context, goalState) {
            return Column(
              children: [
                for (final goal in goalState.goals)
                  if (goal.status == GoalStatus.active &&
                      actionState.shortfalls[goal.id] != null)
                    GoalShortfallCard(
                      goal: goal,
                      shortfall: actionState.shortfalls[goal.id]!,
                    ),
              ],
            );
          },
        );
      },
    );
  }
}

/// Small marker for goal rows: this goal does not fit as planned.
class GoalShortfallBadge extends StatelessWidget {
  const GoalShortfallBadge({super.key, required this.goalId});
  final String goalId;

  @override
  Widget build(BuildContext context) {
    final DailyActionCubit cubit;
    try {
      cubit = context.read<DailyActionCubit>();
    } catch (_) {
      // No provider above: rows can render without the planner (previews, isolated widgets).
      return const SizedBox.shrink();
    }
    return BlocBuilder<DailyActionCubit, DailyActionState>(
      bloc: cubit,
      buildWhen: (a, b) =>
          a.shortfalls.containsKey(goalId) != b.shortfalls.containsKey(goalId),
      builder: (context, state) => state.shortfalls.containsKey(goalId)
          ? _badge(context)
          : const SizedBox.shrink(),
    );
  }

  Widget _badge(BuildContext context) {
    final accent = PlanningStyle.accent(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(8),
          border: Border.fromBorderSide(PlanningStyle.border(context)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.event_busy_outlined, size: 14, color: accent),
            const SizedBox(width: 4),
            Text(
              context.l10n.goalDoesNotFitBadge,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
