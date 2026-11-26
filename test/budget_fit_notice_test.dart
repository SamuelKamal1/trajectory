import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/budget_fit_notice.dart';

/// The budget-fit notice must estimate a recurring goal's minutes for a day
/// from the sessions that actually land on that day, not from the whole
/// period's frequency: a 3x/week, 20-minute goal costs 20 minutes on a
/// session day and nothing on the other days (it used to claim 60 daily).
void main() {
  final now = DateTime.now();
  final today = DateTime.utc(now.year, now.month, now.day);

  Goal weeklyGoal() => Goal(
    id: 'sport',
    title: 'Sport',
    type: GoalType.recurring,
    startDate: today,
    endDate: today.add(const Duration(days: 6)),
    frequency: 3,
    period: GoalPeriod.weekly,
    durationMinutes: 20,
  );

  test('weekly goal: a session day costs one session, not the whole week',
      () {
    // Started yesterday, the planner lands exactly one session today.
    final goal = Goal(
      id: 'sport',
      title: 'Sport',
      type: GoalType.recurring,
      startDate: today.subtract(const Duration(days: 1)),
      endDate: today.add(const Duration(days: 5)),
      frequency: 3,
      period: GoalPeriod.weekly,
      durationMinutes: 20,
    );
    expect(
      BudgetFitNotice.estimateTodayMinutes(goal, today),
      20.0,
      reason: 'one 20-minute session lands today; the old code claimed 60',
    );
  });

  test('weekly goal: days without a session have no estimate', () {
    // Collect the session days the planner picked for this week.
    final sessionDays = <int>{};
    for (var i = 0; i < 7; i++) {
      final day = today.add(Duration(days: i));
      if (BudgetFitNotice.estimateTodayMinutes(weeklyGoal(), day) != null) {
        sessionDays.add(i);
      }
    }
    // Exactly 3 session days at 20 minutes each; the other 4 days are null.
    expect(sessionDays.length, 3);
    for (var i = 0; i < 7; i++) {
      final day = today.add(Duration(days: i));
      expect(
        BudgetFitNotice.estimateTodayMinutes(weeklyGoal(), day),
        sessionDays.contains(i) ? 20.0 : isNull,
      );
    }
  });

  test('daily goal: every in-range day costs frequency x session length', () {
    final daily = Goal(
      id: 'walk',
      title: 'Walk',
      type: GoalType.recurring,
      startDate: today,
      endDate: today.add(const Duration(days: 2)),
      frequency: 2,
      period: GoalPeriod.daily,
      durationMinutes: 15,
    );
    expect(BudgetFitNotice.estimateTodayMinutes(daily, today), 30.0);
    expect(
      BudgetFitNotice.estimateTodayMinutes(
        daily,
        today.add(const Duration(days: 5)),
      ),
      isNull,
      reason: 'outside the goal range there is no planned work',
    );
  });
}
