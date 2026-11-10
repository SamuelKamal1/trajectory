import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';
import 'package:trajectory/features/Goals/data/models/goal_period.dart';

void main() {
  final service = GoalPlanningService();

  GoalPlanningInput input({
    DateTime? startDate,
    DateTime? endDate,
    double target = 10,
    double current = 0,
  }) {
    return GoalPlanningInput(
      goalId: 'goal-1',
      startDate: startDate ?? DateTime(2026, 1, 1),
      endDate: endDate ?? DateTime(2026, 1, 3),
      targetAmount: target,
      currentAmount: current,
      unit: 'pages',
    );
  }

  group('GoalPlanningInput', () {
    test('normalizes dates to UTC calendar midnights', () {
      final value = input(
        startDate: DateTime(2026, 3, 8, 23, 45),
        endDate: DateTime(2026, 3, 9, 2),
      );

      expect(value.startDate, DateTime.utc(2026, 3, 8));
      expect(value.endDate, DateTime.utc(2026, 3, 9));
    });

    test('rejects invalid target, progress, dates, and frequency', () {
      expect(() => input(target: 0), throwsArgumentError);
      expect(() => input(current: -1), throwsArgumentError);
      expect(() => input(current: 11), throwsArgumentError);
      expect(
        () => input(
          startDate: DateTime(2026, 1, 2),
          endDate: DateTime(2026, 1, 1),
        ),
        throwsArgumentError,
      );
      expect(
        () => GoalPlanningInput(
          goalId: 'goal-1',
          startDate: DateTime(2026),
          endDate: DateTime(2026),
          targetAmount: 1,
          unit: 'pages',
          frequency: 2,
        ),
        throwsArgumentError,
      );
    });
  });

  group('GoalPlanningService', () {
    test('creates recurring daily actions for a habit schedule', () {
      final result = service.planRecurring(
        goalId: 'habit-1',
        startDate: DateTime(2026, 1, 1),
        endDate: DateTime(2026, 1, 3),
        frequency: 1,
        period: GoalPeriod.daily,
        durationMinutes: 30,
      );

      expect(result.actions, hasLength(3));
      expect(
        result.actions.map((action) => action.actionDate),
        [
          DateTime.utc(2026, 1, 1),
          DateTime.utc(2026, 1, 2),
          DateTime.utc(2026, 1, 3),
        ],
      );
      expect(result.actions.every((action) => action.unit == 'minutes'), isTrue);
      expect(result.actions.every((action) => action.plannedValue == 30), isTrue);
    });

    test('creates weekly recurring occurrences within each week', () {
      final result = service.planRecurring(
        goalId: 'habit-1',
        startDate: DateTime(2026, 1, 1),
        endDate: DateTime(2026, 1, 14),
        frequency: 2,
        period: GoalPeriod.weekly,
      );

      expect(result.actions, hasLength(4));
      expect(
        result.actions.map((action) => action.actionDate),
        [
          DateTime.utc(2026, 1, 2),
          DateTime.utc(2026, 1, 4),
          DateTime.utc(2026, 1, 9),
          DateTime.utc(2026, 1, 11),
        ],
      );
    });

    test('creates one deterministic action per inclusive day', () {
      final result = service.plan(input(target: 10));

      expect(result.actions, hasLength(3));
      expect(result.actions.map((action) => action.actionDate), [
        DateTime.utc(2026, 1, 1),
        DateTime.utc(2026, 1, 2),
        DateTime.utc(2026, 1, 3),
      ]);
      expect(result.actions.map((action) => action.plannedValue), [
        3.34,
        3.33,
        3.33,
      ]);
      expect(result.actions.map((action) => action.id), [
        'goal-1-2026-01-01',
        'goal-1-2026-01-02',
        'goal-1-2026-01-03',
      ]);
    });

    test('supports a one-day plan and a ten-day plan', () {
      final oneDay = service.plan(
        input(
          startDate: DateTime(2026, 1, 1),
          endDate: DateTime(2026, 1, 1),
          target: 4,
        ),
      );
      final tenDays = service.plan(
        input(endDate: DateTime(2026, 1, 10), target: 10),
      );

      expect(oneDay.actions, hasLength(1));
      expect(oneDay.actions.single.plannedValue, 4);
      expect(tenDays.actions, hasLength(10));
      expect(
        tenDays.actions.fold<double>(
          0,
          (sum, action) => sum + action.plannedValue,
        ),
        closeTo(10, 0.000001),
      );
    });

    test('plans past deadlines deterministically for recovery', () {
      final result = service.plan(
        input(
          startDate: DateTime(2025, 1, 1),
          endDate: DateTime(2025, 1, 3),
          target: 3,
        ),
      );

      expect(result.actions, hasLength(3));
      expect(
        result.actions.every((action) => action.completedValue == 0),
        isTrue,
      );
    });

    test('preserves remaining total and does not plan completed goals', () {
      final result = service.plan(input(target: 10, current: 4));
      expect(
        result.actions.fold<double>(
          0,
          (sum, action) => sum + action.plannedValue,
        ),
        closeTo(6, 0.000001),
      );
      expect(service.plan(input(target: 10, current: 10)).actions, isEmpty);
    });

    test('supports completing, undoing, and skipping an action', () {
      final action = service.plan(input()).actions.first;
      final completed = action.complete(completedAt: DateTime.utc(2026));

      expect(completed.status, DailyActionStatus.completed);
      expect(completed.completedValue, action.plannedValue);
      expect(completed.completedAt, DateTime.utc(2026));
      expect(completed.undo().status, DailyActionStatus.planned);
      expect(completed.undo().completedValue, 0);
      expect(action.skip().status, DailyActionStatus.skipped);
    });
  });
}
