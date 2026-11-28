import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';

void main() {
  const service = GoalStatsService();
  final today = DateTime.utc(2026, 6, 10);

  DailyAction action(String id, DateTime date, DailyActionStatus status) {
    return DailyAction(
      id: id,
      goalId: 'goal-1',
      actionDate: date,
      plannedValue: 10,
      completedValue: status == DailyActionStatus.completed ? 10 : 0,
      unit: 'pages',
      status: status,
    );
  }

  test('required pace spreads the remaining amount over the days left', () {
    final stats = service.compute(
      targetAmount: 100,
      currentAmount: 40,
      startDate: DateTime.utc(2026, 6, 1),
      endDate: DateTime.utc(2026, 6, 19),
      actions: const [],
      today: today,
    );
    // 60 remaining over Jun 10..19 inclusive (10 days).
    expect(stats.daysLeft, 10);
    expect(stats.requiredDailyPace, 6);
  });

  test('no days left means the full remainder is due today', () {
    final stats = service.compute(
      targetAmount: 100,
      currentAmount: 40,
      startDate: DateTime.utc(2026, 6, 1),
      endDate: DateTime.utc(2026, 6, 5),
      actions: const [],
      today: today,
    );
    expect(stats.daysLeft, 0);
    expect(stats.requiredDailyPace, 60);
  });

  test('completed and missed days count distinct calendar days', () {
    final stats = service.compute(
      targetAmount: 100,
      currentAmount: 20,
      startDate: DateTime.utc(2026, 6, 1),
      endDate: DateTime.utc(2026, 6, 19),
      actions: [
        action('a1', DateTime.utc(2026, 6, 1), DailyActionStatus.completed),
        action('a2', DateTime.utc(2026, 6, 1), DailyActionStatus.completed),
        action('a3', DateTime.utc(2026, 6, 2), DailyActionStatus.missed),
        action('a4', DateTime.utc(2026, 6, 3), DailyActionStatus.missed),
      ],
      today: today,
    );
    expect(stats.completedDays, 1);
    expect(stats.missedDays, 2);
  });

  test('a day completes only when no planned or missed action is left', () {
    GoalStats stats(List<DailyAction> actions) => service.compute(
      targetAmount: 100,
      currentAmount: 20,
      startDate: DateTime.utc(2026, 6, 1),
      endDate: DateTime.utc(2026, 6, 19),
      actions: actions,
      today: today,
    );
    final d1 = DateTime.utc(2026, 6, 1);
    // One of two done, one still planned (today): not completed.
    var s = stats([
      action('a', today, DailyActionStatus.completed),
      action('b', today, DailyActionStatus.planned),
    ]);
    expect(s.completedDays, 0);
    expect(s.missedDays, 0);
    // Past day, one done and one missed: not completed, counted as missed.
    s = stats([
      action('a', d1, DailyActionStatus.completed),
      action('b', d1, DailyActionStatus.missed),
    ]);
    expect(s.completedDays, 0);
    expect(s.missedDays, 1);
    // Done plus skipped: completed.
    s = stats([
      action('a', d1, DailyActionStatus.completed),
      action('b', d1, DailyActionStatus.skipped),
    ]);
    expect(s.completedDays, 1);
    expect(s.missedDays, 0);
    // Today: one done, the rest moved off today: completed.
    s = stats([
      action('a', today, DailyActionStatus.completed),
      action('b', today, DailyActionStatus.rescheduled),
    ]);
    expect(s.completedDays, 1);
    expect(s.missedDays, 0);
    // Past day whose other work was replanned counts as unfinished (missed).
    s = stats([
      action('a', d1, DailyActionStatus.completed),
      action('b', d1, DailyActionStatus.rescheduled),
    ]);
    expect(s.completedDays, 0);
    expect(s.missedDays, 1);
    // Only skipped: neither completed nor missed.
    s = stats([action('a', d1, DailyActionStatus.skipped)]);
    expect(s.completedDays, 0);
    expect(s.missedDays, 0);
  });

  test('forecast uses the average completion rate so far', () {
    // 20 done over Jun 1..10 (10 days) = 2/day; 80 remaining -> 40 days.
    final stats = service.compute(
      targetAmount: 100,
      currentAmount: 20,
      startDate: DateTime.utc(2026, 6, 1),
      endDate: DateTime.utc(2026, 12, 31),
      actions: const [],
      today: today,
    );
    expect(stats.forecastedCompletion, today.add(const Duration(days: 40)));
  });

  test('forecast is null without completion history', () {
    final stats = service.compute(
      targetAmount: 100,
      currentAmount: 0,
      startDate: DateTime.utc(2026, 6, 1),
      endDate: DateTime.utc(2026, 6, 19),
      actions: const [],
      today: today,
    );
    expect(stats.forecastedCompletion, isNull);
  });

  test('a finished goal forecasts today and needs no pace', () {
    final stats = service.compute(
      targetAmount: 100,
      currentAmount: 100,
      startDate: DateTime.utc(2026, 6, 1),
      endDate: DateTime.utc(2026, 6, 19),
      actions: const [],
      today: today,
    );
    expect(stats.requiredDailyPace, 0);
    expect(stats.forecastedCompletion, today);
  });
}
