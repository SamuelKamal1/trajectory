import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:trajectory/core/utils/number_format.dart';
import 'package:trajectory/core/widgets/planning_notice.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';
import 'package:trajectory/features/Goals/domain/services/workload_service.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_form_cubit.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_form_state.dart';

/// Live estimate of how the goal being added or edited affects today's known
/// workload against the daily time budget from the "Today's time and
/// priorities" panel. Advisory only: it never blocks saving. Shown only when
/// a budget is set and the goal carries a time estimate, because unknown-time
/// work cannot be compared against a time budget.
class BudgetFitNotice extends StatefulWidget {
  const BudgetFitNotice({super.key, required this.model, this.database});

  final GoalFormCubit model;

  /// Database override for tests; production uses the default database.
  final GoalDatabase? database;

  /// Estimated planned minutes for [goal] on [today], or null when it
  /// cannot be estimated (no time estimate, incomplete fields, or no work
  /// planned for that day).
  static double? estimateTodayMinutes(Goal goal, DateTime today) {
    if (goal.type == GoalType.quantitative) {
      final target = goal.targetValue;
      final unit = goal.unit;
      final end = goal.deadline ?? goal.endDate;
      final rate = goal.minutesPerUnit;
      if (target == null || unit == null || end == null || rate == null) {
        return null;
      }
      if (goal.currentValue >= target) return 0;
      final start = goal.startDate.isAfter(today) ? goal.startDate : today;
      if (end.isBefore(start)) return null;
      try {
        final plan = GoalPlanningService().plan(
          GoalPlanningInput(
            goalId: goal.id,
            startDate: start,
            endDate: end,
            targetAmount: target,
            currentAmount: goal.currentValue,
            unit: unit,
            availableWeekdays: goal.availableWeekdays,
            dailyCap: goal.dailyCap,
          ),
        );
        final todayActions = plan.actions
            .where((a) => a.actionDate == start)
            .fold<double>(0, (sum, a) => sum + a.plannedValue);
        return todayActions * rate;
      } catch (_) {
        return null;
      }
    }
    if (goal.type == GoalType.recurring) {
      final frequency = goal.frequency;
      if (frequency == null || goal.period == null) return null;
      // A habit with no end date still spends time today: estimate it over
      // the rolling window instead of skipping it.
      final end = goal.endDate ?? RecurringHorizon().planningEnd(goal, today);
      final perSession = goal.durationMinutes?.toDouble() ?? goal.minutesPerUnit;
      if (perSession == null) return null;
      // Weekly and monthly goals spread their sessions across specific days,
      // so ask the planner which sessions actually land on today instead of
      // counting the full period frequency for every day.
      try {
        final plan = GoalPlanningService().planRecurring(
          goalId: goal.id,
          startDate: goal.startDate,
          endDate: end,
          frequency: frequency,
          period: goal.period!,
          durationMinutes: goal.durationMinutes,
          availableWeekdays: goal.availableWeekdays,
        );
        final sessionsToday = plan.actions
            .where((a) => a.actionDate == today)
            .length;
        if (sessionsToday == 0) return null;
        return sessionsToday * perSession;
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  @override
  State<BudgetFitNotice> createState() => _BudgetFitNoticeState();
}

class _BudgetFitNoticeState extends State<BudgetFitNotice> {
  double? _budget;
  double _otherMinutes = 0;
  bool _loaded = false;
  StreamSubscription<GoalFormState>? _subscription;

  GoalFormCubit get _model => widget.model;

  @override
  void initState() {
    super.initState();
    for (final controller in [
      _model.targetValueController,
      _model.currentValueController,
      _model.dailyCapController,
      _model.minutesPerUnitController,
      _model.durationMinutesController,
      _model.frequencyController,
    ]) {
      controller.addListener(_onChanged);
    }
    _subscription = _model.stream.listen((_) => _onChanged());
    _load();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    final database = widget.database ?? GoalDatabase();
    final db = await database.database;
    final rows = await db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: ['daily_minutes'],
    );
    final budget = rows.isEmpty
        ? null
        : double.tryParse(rows.single['value'] as String);
    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final goals = await SqliteGoalRepository(database: database).getGoals();
    final actions = await SqliteDailyActionRepository(
      database: database,
    ).getForDate(today);
    final editingId = _model.initialGoal?.id;
    final otherGoals = goals.where((g) => g.id != editingId).toList();
    final otherActions = actions.where((a) => a.goalId != editingId).toList();
    final workload = workloadForDay(otherGoals, otherActions, today);
    if (mounted) {
      setState(() {
        _budget = budget;
        _otherMinutes = workload.knownMinutes;
        _loaded = true;
      });
    }
  }

  /// Estimated planned minutes for the goal in the form for today, or null
  /// when it cannot be estimated (no estimate, incomplete fields, or no work
  /// planned for today).
  double? _estimateTodayMinutes() {
    final Goal goal;
    try {
      goal = _model.createGoal();
    } catch (_) {
      return null;
    }
    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    return BudgetFitNotice.estimateTodayMinutes(goal, today);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    for (final controller in [
      _model.targetValueController,
      _model.currentValueController,
      _model.dailyCapController,
      _model.minutesPerUnitController,
      _model.durationMinutesController,
      _model.frequencyController,
    ]) {
      controller.removeListener(_onChanged);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final budget = _budget;
    if (!_loaded || budget == null) return const SizedBox.shrink();
    final estimate = _estimateTodayMinutes();
    if (estimate == null) return const SizedBox.shrink();
    final total = _otherMinutes + estimate;
    final fits = total <= budget;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: PlanningNotice(
        message: fits
            ? context.l10n.budgetFitOk(
                formatQuantity(total),
                formatQuantity(budget),
              )
            : context.l10n.budgetFitOver(
                formatQuantity(total),
                formatQuantity(budget),
              ),
      ),
    );
  }
}
