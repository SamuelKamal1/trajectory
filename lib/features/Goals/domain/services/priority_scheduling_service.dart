import '../models/daily_action.dart';

/// One quantitative goal taking part in budget-aware scheduling.
class SchedulableGoal {
  const SchedulableGoal({
    required this.id,
    required this.title,
    required this.startDate,
    required this.endDate,
    required this.remainingUnits,
    required this.unit,
    this.priority = 0,
    this.minutesPerUnit,
    this.splitUnits = false,
    this.dailyCap,
    this.availableWeekdays = const [],
    this.initialPlacedCents,
    this.initialUnplacedCents,
  });

  final String id;
  final String title;

  /// First day work may be placed on (calendar day, inclusive).
  final DateTime startDate;

  /// Deadline (calendar day, inclusive).
  final DateTime endDate;

  /// Units still to place across [startDate]..[endDate].
  final double remainingUnits;
  final String unit;

  /// Smaller number wins the day's minutes first.
  final int priority;

  /// Known time cost per unit; null means the goal does not spend budget.
  final double? minutesPerUnit;

  /// Each unit is its own action, so day shares are whole units.
  final bool splitUnits;

  /// Per-day unit cap; null means uncapped.
  final double? dailyCap;
  final List<int> availableWeekdays;

  /// Existing per-day allocations in centi-units (plannedValue × 100),
  /// taken from the goal's current plan. When provided, the allocator
  /// rebalances these instead of computing a fresh even split, and skips
  /// the feasibility check the single-goal planner already enforced.
  final Map<DateTime, int>? initialPlacedCents;

  /// Units the goal is still owed beyond what its current rows hold, in
  /// centi-units: work an earlier pass reported as a conflict. The
  /// allocator tries to place these first, so once the budget has room
  /// again the missing units return to the plan instead of staying
  /// silently dropped.
  final int? initialUnplacedCents;

  /// Countable units (pages, lessons, ...) move only as whole units, the
  /// same granularity [GoalPlanningService] plans them in.
  bool get isCountable => splitUnits;
}

/// A goal whose remaining work cannot fit before its deadline once the
/// daily minute budget is shared by priority.
class ScheduleConflict {
  const ScheduleConflict({
    required this.goalId,
    required this.goalTitle,
    required this.unplacedUnits,
    required this.missingMinutes,
    required this.competingGoalTitles,
  });

  final String goalId;
  final String goalTitle;
  final double unplacedUnits;

  /// Minutes that did not fit before the deadline; 0 when the goal has no
  /// known minutes per unit.
  final double missingMinutes;

  /// Titles of goals holding minutes on this goal's allowed days,
  /// highest priority first.
  final List<String> competingGoalTitles;
}

class PriorityScheduleResult {
  const PriorityScheduleResult({
    required this.actionsByGoal,
    required this.conflicts,
  });

  /// Planned future actions per goal id. Days with zero units are omitted.
  final Map<String, List<DailyAction>> actionsByGoal;
  final List<ScheduleConflict> conflicts;
}

/// Allocates quantitative goals across the shared daily minute budget.
///
/// Every goal starts from the same even split [GoalPlanningService] would
/// produce. When a day then exceeds the budget, only the excess minutes
/// move: the lowest-priority goal with known minutes on that day gives up
/// just enough units, which land on its nearest later allowed day that
/// still has budget room and cap room. A higher-priority goal is never
/// touched while a lower-priority one still has units on that day; when
/// the lowest-priority goal has no later day left, its excess becomes
/// unplaced instead. Goals without a known minutes-per-unit never spend
/// budget and are never moved. What still does not fit before a goal's
/// deadline is reported as a [ScheduleConflict], not silently dropped.
class PrioritySchedulingService {
  static const int _precision = 100;

  PriorityScheduleResult schedule({
    required List<SchedulableGoal> goals,
    required double? dailyBudgetMinutes,

    /// Minutes already pinned per calendar day (recurring habits with a
    /// known duration). Habit minutes are never moved.
    Map<DateTime, double> reservedMinutes = const {},
  }) {
    if (goals.isEmpty) {
      return const PriorityScheduleResult(actionsByGoal: {}, conflicts: []);
    }
    // Per-goal per-day allocations in centi-units (integers avoid drift).
    final placed = <String, Map<DateTime, int>>{};
    final allowedDaysByGoal = <String, List<DateTime>>{};
    final unplacedCents = <String, int>{};
    final conflicts = <ScheduleConflict>[];

    for (final goal in goals) {
      final days = _allowedDays(goal);
      allowedDaysByGoal[goal.id] = days;
      final initial = goal.initialPlacedCents;
      if (initial != null) {
        placed[goal.id] = {
          for (final entry in initial.entries)
            if (entry.value > 0) _calendar(entry.key): entry.value,
        };
      } else {
        final totalCents = (goal.remainingUnits * _precision).round();
        final capCents = _capCents(goal);
        if (days.isEmpty ||
            (capCents != null && capCents * days.length < totalCents)) {
          // Same infeasible condition the single-goal planner reports.
          throw StateError('planInfeasible:${goal.id}');
        }
        placed[goal.id] = _evenSplit(days, totalCents);
      }
      unplacedCents[goal.id] = goal.initialUnplacedCents ?? 0;
    }

    if (dailyBudgetMinutes != null) {
      // First, restore units an earlier conflict left unplaced: they are
      // still owed by the goal and return to the plan as soon as some day
      // has cap and budget room. Higher-priority goals reclaim first.
      final byPriority = [...goals]
        ..sort((a, b) => a.priority.compareTo(b.priority));
      for (final goal in byPriority) {
        var owed = unplacedCents[goal.id]!;
        if (owed <= 0) continue;
        for (final day in allowedDaysByGoal[goal.id]!) {
          if (owed <= 0) break;
          final capCents = _capCents(goal);
          final current = placed[goal.id]![day] ?? 0;
          var room = capCents == null ? owed : capCents - current;
          final rate = goal.minutesPerUnit;
          if (rate != null) {
            final reserved = reservedMinutes[_calendar(day)] ?? 0;
            var available = dailyBudgetMinutes - reserved;
            if (available < 0) available = 0;
            final budgetRoomCents =
                ((available - _placedMinutes(goals, placed, day)) /
                        rate *
                        _precision)
                    .floor();
            if (budgetRoomCents < room) room = budgetRoomCents;
          }
          if (room > owed) room = owed;
          if (goal.isCountable) room = (room ~/ _precision) * _precision;
          if (room <= 0) continue;
          placed[goal.id]![day] = current + room;
          owed -= room;
        }
        unplacedCents[goal.id] = owed;
      }

      final horizon = <DateTime>{
        for (final days in allowedDaysByGoal.values) ...days,
        for (final days in placed.values) ...days.keys,
      }.toList()
        ..sort();
      for (final day in horizon) {
        final reserved = reservedMinutes[_calendar(day)] ?? 0;
        var available = dailyBudgetMinutes - reserved;
        if (available < 0) available = 0;
        var guard = goals.length * 8 + 8;
        var excess = _placedMinutes(goals, placed, day) - available;
        // Sub-minute excess is a rounding artifact of centi-unit
        // allocations, not real overbooking: ignore it.
        while (excess > 0.5 && guard-- > 0) {
          // Always the lowest-priority goal on the day; a higher-priority
          // goal is never moved for a lower-priority one.
          final victim = _lowestPriorityPlaced(goals, placed, day);
          if (victim == null) break;
          final rate = victim.minutesPerUnit!;
          final onDay = placed[victim.id]![day]!;
          final excessCents = (excess / rate * _precision).ceil();
          var carried = victim.isCountable
              ? ((excessCents + _precision - 1) ~/ _precision) * _precision
              : excessCents;
          if (carried > onDay) carried = onDay;
          placed[victim.id]![day] = onDay - carried;
          if (placed[victim.id]![day] == 0) placed[victim.id]!.remove(day);

          final later = allowedDaysByGoal[victim.id]!
              .where((d) => d.isAfter(day))
              .toList();
          for (final target in later) {
            if (carried <= 0) break;
            final capCents = _capCents(victim);
            final current = placed[victim.id]![target] ?? 0;
            var room = capCents == null ? carried : capCents - current;
            final targetReserved =
                reservedMinutes[_calendar(target)] ?? 0;
            var targetAvailable = dailyBudgetMinutes - targetReserved;
            if (targetAvailable < 0) targetAvailable = 0;
            final budgetRoomCents =
                ((targetAvailable - _placedMinutes(goals, placed, target)) /
                        rate *
                        _precision)
                    .floor();
            if (budgetRoomCents < room) room = budgetRoomCents;
            if (room > carried) room = carried;
            if (victim.isCountable) room = (room ~/ _precision) * _precision;
            if (room <= 0) continue;
            placed[victim.id]![target] = current + room;
            carried -= room;
          }
          if (carried > 0) {
            unplacedCents[victim.id] = unplacedCents[victim.id]! + carried;
          }
          excess = _placedMinutes(goals, placed, day) - available;
        }      }
    }

    final actionsByGoal = <String, List<DailyAction>>{};
    for (final goal in goals) {
      final actions = <DailyAction>[];
      final days = placed[goal.id]!.keys.toList()..sort();
      for (final day in days) {
        final cents = placed[goal.id]![day]!;
        if (cents <= 0) continue;
        actions.add(
          DailyAction(
            id: _actionId(goal.id, day),
            goalId: goal.id,
            actionDate: day,
            plannedValue: cents / _precision,
            unit: goal.unit,
          ),
        );
      }
      actionsByGoal[goal.id] = List.unmodifiable(actions);

      final unplaced = unplacedCents[goal.id]!;
      final missingMinutes = goal.minutesPerUnit == null
          ? 0.0
          : unplaced / _precision * goal.minutesPerUnit!;
      // Sub-minute leftovers of continuous goals are centi-rounding dust,
      // not a scheduling problem worth showing.
      if (unplaced > 0 && (goal.isCountable || missingMinutes >= 1)) {
        final competing =
            goals
                .where(
                  (other) =>
                      other.id != goal.id &&
                      other.minutesPerUnit != null &&
                      (placed[other.id]?.keys.any(
                            (d) => allowedDaysByGoal[goal.id]!.contains(d),
                          ) ??
                          false),
                )
                .toList()
              ..sort((a, b) => a.priority.compareTo(b.priority));
        conflicts.add(
          ScheduleConflict(
            goalId: goal.id,
            goalTitle: goal.title,
            unplacedUnits: unplaced / _precision,
            missingMinutes: missingMinutes,
            competingGoalTitles: List.unmodifiable(
              competing.map((g) => g.title),
            ),
          ),
        );
      }
    }

    return PriorityScheduleResult(
      actionsByGoal: Map.unmodifiable(actionsByGoal),
      conflicts: List.unmodifiable(conflicts),
    );
  }

  /// Even split of [totalCents] over [days], earlier days taking the
  /// remainder — identical to [GoalPlanningService.plan].
  Map<DateTime, int> _evenSplit(List<DateTime> days, int totalCents) {
    final base = totalCents ~/ days.length;
    final remainder = totalCents % days.length;
    return {
      for (var i = 0; i < days.length; i++)
        if (base + (i < remainder ? 1 : 0) > 0)
          days[i]: base + (i < remainder ? 1 : 0),
    };
  }

  SchedulableGoal? _lowestPriorityPlaced(
    List<SchedulableGoal> goals,
    Map<String, Map<DateTime, int>> placed,
    DateTime day,
  ) {
    final candidates = goals.where((g) {
      return g.minutesPerUnit != null && (placed[g.id]?[day] ?? 0) > 0;
    }).toList();
    if (candidates.isEmpty) return null;
    candidates.sort((a, b) {
      final byPriority = b.priority.compareTo(a.priority);
      return byPriority != 0 ? byPriority : a.id.compareTo(b.id);
    });
    return candidates.first;
  }

  double _placedMinutes(
    List<SchedulableGoal> goals,
    Map<String, Map<DateTime, int>> placed,
    DateTime day,
  ) {
    var minutes = 0.0;
    for (final g in goals) {
      final cents = placed[g.id]?[day] ?? 0;
      if (cents > 0 && g.minutesPerUnit != null) {
        minutes += cents / _precision * g.minutesPerUnit!;
      }
    }
    return minutes;
  }

  int? _capCents(SchedulableGoal goal) => goal.dailyCap == null
      ? null
      : (goal.dailyCap! * _precision).floor();

  List<DateTime> _allowedDays(SchedulableGoal goal) {
    final start = _calendar(goal.startDate);
    final end = _calendar(goal.endDate);
    if (end.isBefore(start)) return const [];
    final days = <DateTime>[];
    for (var d = start; !d.isAfter(end); d = d.add(const Duration(days: 1))) {
      if (goal.availableWeekdays.isEmpty ||
          goal.availableWeekdays.contains(d.weekday)) {
        days.add(d);
      }
      if (days.length > 3660) {
        throw ArgumentError('Use a planning range of ten years or less.');
      }
    }
    return days;
  }

  DateTime _calendar(DateTime value) =>
      DateTime.utc(value.year, value.month, value.day);

  String _actionId(String goalId, DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$goalId-${date.year}-$month-$day';
  }
}
