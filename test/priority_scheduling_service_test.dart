import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/features/Goals/domain/services/priority_scheduling_service.dart';

SchedulableGoal goal({
  String id = 'g1',
  String title = 'Goal',
  int priority = 0,
  double? minutesPerUnit,
  double? dailyCap,
  List<int> availableWeekdays = const [],
  required DateTime start,
  required DateTime end,
  required double remaining,
}) {
  return SchedulableGoal(
    id: id,
    title: title,
    startDate: start,
    endDate: end,
    remainingUnits: remaining,
    unit: 'unit',
    priority: priority,
    minutesPerUnit: minutesPerUnit,
    dailyCap: dailyCap,
    availableWeekdays: availableWeekdays,
  );
}

DateTime day(int offset) => DateTime.utc(2026, 11, 24 + offset);

double dayValue(PriorityScheduleResult r, String id, int offset) {
  final actions = r.actionsByGoal[id]!;
  for (final a in actions) {
    if (a.actionDate == day(offset)) return a.plannedValue;
  }
  return 0;
}

void main() {
  test('without a budget every goal keeps the even split', () {
    final r = PrioritySchedulingService().schedule(
      goals: [
        goal(start: day(0), end: day(3), remaining: 10, minutesPerUnit: 30),
      ],
      dailyBudgetMinutes: null,
    );
    expect(dayValue(r, 'g1', 0), 2.5);
    expect(dayValue(r, 'g1', 1), 2.5);
    expect(dayValue(r, 'g1', 2), 2.5);
    expect(dayValue(r, 'g1', 3), 2.5);
    expect(r.conflicts, isEmpty);
  });

  test('over budget moves only the excess from the lowest-priority goal', () {
    // Two goals, each 60 min/day; budget fits only one per day. High fills
    // days 0-1 completely, so low can only keep day 2; the rest is a
    // conflict, not a silent drop.
    final r = PrioritySchedulingService().schedule(
      goals: [
        goal(
          id: 'high',
          title: 'High',
          priority: 0,
          start: day(0),
          end: day(1),
          remaining: 4,
          minutesPerUnit: 30,
        ),
        goal(
          id: 'low',
          title: 'Low',
          priority: 5,
          start: day(0),
          end: day(2),
          remaining: 6,
          minutesPerUnit: 30,
        ),
      ],
      dailyBudgetMinutes: 60,
    );
    expect(dayValue(r, 'high', 0), 2);
    expect(dayValue(r, 'high', 1), 2);
    expect(dayValue(r, 'low', 0), 0);
    expect(dayValue(r, 'low', 1), 0);
    expect(dayValue(r, 'low', 2), 2);
    expect(r.conflicts, hasLength(1));
    final c = r.conflicts.single;
    expect(c.goalId, 'low');
    expect(c.unplacedUnits, closeTo(4, 1e-9));
    expect(c.missingMinutes, closeTo(120, 1e-6));
    expect(c.competingGoalTitles, contains('High'));
  });

  test('higher priority never moves for a lower one', () {
    final r = PrioritySchedulingService().schedule(
      goals: [
        goal(
          id: 'high',
          title: 'High',
          priority: 0,
          start: day(0),
          end: day(0),
          remaining: 2,
          minutesPerUnit: 30,
        ),
        goal(
          id: 'low',
          title: 'Low',
          priority: 9,
          start: day(0),
          end: day(1),
          remaining: 2,
          minutesPerUnit: 30,
        ),
      ],
      dailyBudgetMinutes: 60,
    );
    // 120 min wanted on day 0, budget 60: low (priority 9) moves, high stays.
    expect(dayValue(r, 'high', 0), 2);
    expect(dayValue(r, 'low', 0), 0);
    expect(dayValue(r, 'low', 1), 2);
    expect(r.conflicts, isEmpty);
  });

  test('reserved habit minutes shrink the day budget', () {
    // 30 min habit pins day 0. A and B each want 60 min/day over 2 days,
    // budget 90: day 0 has 60 free, day 1 has 90. Only 150 of 240 goal
    // minutes fit; B (lower priority) loses 90.
    final r = PrioritySchedulingService().schedule(
      goals: [
        goal(
          id: 'a',
          title: 'A',
          start: day(0),
          end: day(1),
          remaining: 4,
          minutesPerUnit: 30,
        ),
        goal(
          id: 'b',
          title: 'B',
          priority: 3,
          start: day(0),
          end: day(1),
          remaining: 4,
          minutesPerUnit: 30,
        ),
      ],
      dailyBudgetMinutes: 90,
      reservedMinutes: {day(0): 30},
    );
    expect(dayValue(r, 'a', 0), 2);
    expect(dayValue(r, 'a', 1), 2);
    expect(dayValue(r, 'b', 0), 0);
    expect(dayValue(r, 'b', 1), 1);
    expect(r.conflicts, hasLength(1));
    final c = r.conflicts.single;
    expect(c.goalId, 'b');
    expect(c.missingMinutes, closeTo(90, 1e-6));
  });

  test('what cannot fit before the deadline becomes a conflict', () {
    // Low ends day 0; 120 min wanted, budget 60, no later day for low.
    final r = PrioritySchedulingService().schedule(
      goals: [
        goal(
          id: 'high',
          title: 'High',
          priority: 0,
          start: day(0),
          end: day(1),
          remaining: 4,
          minutesPerUnit: 30,
        ),
        goal(
          id: 'low',
          title: 'Low',
          priority: 8,
          start: day(0),
          end: day(0),
          remaining: 2,
          minutesPerUnit: 30,
        ),
      ],
      dailyBudgetMinutes: 60,
    );
    expect(r.conflicts, hasLength(1));
    final c = r.conflicts.single;
    expect(c.goalId, 'low');
    expect(c.unplacedUnits, closeTo(2, 1e-9));
    expect(c.missingMinutes, closeTo(60, 1e-6));
    expect(c.competingGoalTitles, contains('High'));
  });

  test('daily cap keeps moved units from overflowing one day', () {
    final r = PrioritySchedulingService().schedule(
      goals: [
        goal(
          id: 'high',
          title: 'High',
          priority: 0,
          start: day(0),
          end: day(0),
          remaining: 2,
          minutesPerUnit: 30,
        ),
        goal(
          id: 'low',
          title: 'Low',
          priority: 5,
          start: day(0),
          end: day(2),
          remaining: 3,
          minutesPerUnit: 30,
          dailyCap: 2,
        ),
      ],
      dailyBudgetMinutes: 60,
    );
    // Low starts at 1/day (cap 2). Day 0 overflow moves its 1 unit to
    // day 1 (room 1 under cap); day 1 then holds 2 and day 2 keeps 1.
    expect(dayValue(r, 'low', 0), 0);
    expect(dayValue(r, 'low', 1), 2);
    expect(dayValue(r, 'low', 2), 1);
    expect(r.conflicts, isEmpty);
  });

  test('goals with unknown minutes never move and never spend budget', () {
    final r = PrioritySchedulingService().schedule(
      goals: [
        goal(
          id: 'unknown',
          title: 'Mystery',
          priority: 9,
          start: day(0),
          end: day(1),
          remaining: 4,
        ),
        goal(
          id: 'known',
          title: 'Known',
          priority: 0,
          start: day(0),
          end: day(1),
          remaining: 4,
          minutesPerUnit: 45,
        ),
      ],
      dailyBudgetMinutes: 90,
    );
    expect(dayValue(r, 'unknown', 0), 2);
    expect(dayValue(r, 'unknown', 1), 2);
    expect(dayValue(r, 'known', 0), 2);
    expect(r.conflicts, isEmpty);
  });

  test('cap too small for the horizon stays planInfeasible', () {
    expect(
      () => PrioritySchedulingService().schedule(
        goals: [
          goal(
            start: day(0),
            end: day(1),
            remaining: 10,
            minutesPerUnit: 10,
            dailyCap: 2,
          ),
        ],
        dailyBudgetMinutes: null,
      ),
      throwsA(predicate((e) => e.toString().contains('planInfeasible'))),
    );
  });

  test('available weekdays are the only days used', () {
    // day(0) is Tuesday 2026-11-24 (weekday 2). Allow Wednesday only.
    final r = PrioritySchedulingService().schedule(
      goals: [
        goal(
          start: day(0),
          end: day(2),
          remaining: 6,
          minutesPerUnit: 10,
          availableWeekdays: const [3],
        ),
      ],
      dailyBudgetMinutes: null,
    );
    expect(dayValue(r, 'g1', 0), 0);
    expect(dayValue(r, 'g1', 1), 6);
    expect(dayValue(r, 'g1', 2), 0);
  });
}
