import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/features/Goals/domain/models/daily_action.dart';
import 'package:trajectory/features/Goals/domain/models/daily_action_status.dart';
import 'package:trajectory/features/Goals/domain/services/goal_stats_service.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_activity_chart.dart';

DailyAction action(
  String id,
  DateTime date,
  double planned,
  double completed,
  DailyActionStatus status,
) {
  return DailyAction(
    id: id,
    goalId: 'goal-1',
    actionDate: date,
    plannedValue: planned,
    completedValue: completed,
    unit: 'pages',
    status: status,
    createdAt: date,
    updatedAt: date,
  );
}

void main() {
  final today = DateTime(2026, 11, 23, 15, 30);

  test('bucketActivity groups per calendar day, oldest first', () {
    final buckets = bucketActivity(
      [
        action(
          'a1',
          DateTime(2026, 11, 22, 9),
          10,
          10,
          DailyActionStatus.completed,
        ),
        action(
          'a2',
          DateTime(2026, 11, 22, 18),
          5,
          5,
          DailyActionStatus.completed,
        ),
        action(
          'a3',
          DateTime(2026, 11, 23, 8),
          8,
          0,
          DailyActionStatus.planned,
        ),
        // outside the 14-day window:
        action(
          'a4',
          DateTime(2026, 10, 1),
          100,
          100,
          DailyActionStatus.completed,
        ),
      ],
      today,
      14,
    );

    expect(buckets, hasLength(14));
    expect(buckets.first.date, DateTime(2026, 11, 10));
    expect(buckets.last.date, DateTime(2026, 11, 23));

    final nov22 = buckets[12];
    expect(nov22.planned, 15);
    expect(nov22.completed, 15);
    expect(nov22.hasMissed, isFalse);
    expect(nov22.isFuture, isFalse);

    final todayBucket = buckets.last;
    expect(todayBucket.planned, 8);
    expect(todayBucket.isFuture, isFalse);
  });

  test('bucketActivity flags missed days and excludes future dates', () {
    final buckets = bucketActivity(
      [
        action('a1', DateTime(2026, 11, 20), 10, 0, DailyActionStatus.missed),
        // after the window end (today): excluded, so the chart never shows
        // future days
        action('a2', DateTime(2026, 11, 24), 6, 0, DailyActionStatus.planned),
      ],
      today,
      14,
    );

    expect(buckets[10].hasMissed, isTrue);
    expect(buckets.every((d) => !d.isFuture), isTrue);
    expect(buckets.fold<double>(0, (sum, d) => sum + d.planned), 10);
  });

  test('skipped actions count planned but not completed', () {
    final buckets = bucketActivity(
      [action('a1', DateTime(2026, 11, 23), 10, 0, DailyActionStatus.skipped)],
      today,
      7,
    );
    expect(buckets.last.planned, 10);
    expect(buckets.last.completed, 0);
    expect(buckets.last.hasMissed, isFalse);
  });

  testWidgets('chart renders at 320px with 3x text without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final days = bucketActivity(
      [
        action(
          'a1',
          DateTime(2026, 11, 22),
          10,
          7,
          DailyActionStatus.completed,
        ),
        action('a2', DateTime(2026, 11, 21), 10, 0, DailyActionStatus.missed),
      ],
      DateTime(2026, 11, 23),
      14,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(3)),
            child: SingleChildScrollView(child: GoalActivityChart(days: days)),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('Last 14 days'), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('Missed days'), findsOneWidget);
    expect(find.text('Planned'), findsOneWidget);
  });
}
