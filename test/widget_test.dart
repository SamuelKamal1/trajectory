import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_state.dart';

void main() {
  group('Goal status', () {
    test('exposes a capitalized display label', () {
      expect(GoalStatus.completed.label, 'Completed');
      expect(GoalStatus.fromValue('Completed'), GoalStatus.completed);
      expect(GoalStatus.fromValue('completed'), GoalStatus.completed);
    });
  });

  group('GoalCubit', () {
    late InMemoryGoalRepository repository;
    late GoalCubit cubit;

    setUp(() {
      repository = InMemoryGoalRepository();
      cubit = GoalCubit(repository: repository);
    });

    tearDown(() async {
      await cubit.close();
    });

    test(
      'completes a quantitative goal when progress reaches its target',
      () async {
        final goal = _quantitativeGoal(target: 10, current: 4);
        repository.goals.add(goal);
        await cubit.loadGoals();

        await cubit.updateProgress(goal.id, 10);

        expect(repository.goals.single.status, GoalStatus.completed);
        expect(cubit.state.goals.single.isCompleted, isTrue);
      },
    );

    test(
      'reopens a completed goal when progress drops below its target',
      () async {
        final goal = _quantitativeGoal(
          target: 10,
          current: 10,
          status: GoalStatus.completed,
        );
        repository.goals.add(goal);
        await cubit.loadGoals();

        await cubit.updateProgress(goal.id, 4);

        expect(repository.goals.single.status, GoalStatus.active);
        expect(cubit.state.goals.single.isCompleted, isFalse);
      },
    );
  });

  group('GoalState filters', () {
    test('filters completed and on-track goals', () {
      final state = GoalState(
        goals: [
          _quantitativeGoal(
            id: 'completed',
            target: 10,
            current: 10,
            status: GoalStatus.completed,
          ),
          _quantitativeGoal(id: 'on-track', target: 10, current: 8),
          _quantitativeGoal(id: 'off-track', target: 10, current: 1),
        ],
        selectedFilter: 1,
      );

      expect(
        state.filteredGoals.map((goal) => goal.id),
        containsAll(<String>['completed', 'on-track']),
      );
      expect(
        state.filteredGoals.map((goal) => goal.id),
        isNot(contains('off-track')),
      );
    });
  });
}

Goal _quantitativeGoal({
  String id = 'goal-1',
  double target = 10,
  double current = 0,
  GoalStatus status = GoalStatus.active,
}) {
  return Goal(
    id: id,
    title: 'Test goal',
    type: GoalType.quantitative,
    startDate: DateTime.now().subtract(const Duration(days: 1)),
    targetValue: target,
    currentValue: current,
    unit: 'items',
    status: status,
  );
}

class InMemoryGoalRepository implements GoalRepository {
  final goals = <Goal>[];

  @override
  Future<List<Goal>> getGoals() async => List<Goal>.from(goals);

  @override
  Future<void> saveGoal(Goal goal) async {
    final index = goals.indexWhere((item) => item.id == goal.id);
    if (index == -1) {
      goals.add(goal);
    } else {
      goals[index] = goal;
    }
  }

  @override
  Future<void> deleteGoal(String id) async {
    goals.removeWhere((goal) => goal.id == id);
  }
}
