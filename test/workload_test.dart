import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';
import 'package:trajectory/features/Goals/domain/services/workload_service.dart';

void main() {
  test('time workload separates unknown goals and detects conflicts', () {
    final day = DateTime.utc(2026, 11, 23);
    final goals = [
      Goal(
        id: 'a',
        title: 'a',
        type: GoalType.quantitative,
        startDate: day,
        targetValue: 10,
        unit: 'pages',
        minutesPerUnit: 3,
      ),
      Goal(
        id: 'b',
        title: 'b',
        type: GoalType.quantitative,
        startDate: day,
        targetValue: 10,
        unit: 'km',
      ),
    ];
    final actions = [
      DailyAction(
        id: 'aa',
        goalId: 'a',
        actionDate: day,
        plannedValue: 4,
        unit: 'pages',
      ),
      DailyAction(
        id: 'bb',
        goalId: 'b',
        actionDate: day,
        plannedValue: 2,
        unit: 'km',
      ),
    ];
    final result = workloadForDay(goals, actions, day);
    expect(result.knownMinutes, 12);
    expect(result.unknownGoalIds, {'b'});
    expect(result.exceeds(10), isTrue);
    expect(result.exceeds(null), isFalse);
    expect(workloadForDay(goals, [actions.first.skip()], day).knownMinutes, 0);
  });
}
