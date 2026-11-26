import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_state.dart';
import 'package:trajectory/features/Home/presentation/views/widgets/home_body.dart';
import 'package:trajectory/features/Home/presentation/views/widgets/overall_text_widget.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_banner.dart';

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
    test('status chips list only active goals in that status', () {
      final goals = [
        _quantitativeGoal(
          id: 'completed',
          target: 10,
          current: 10,
          status: GoalStatus.completed,
        ),
        _quantitativeGoal(id: 'on-track', target: 10, current: 8),
        // Far behind schedule with a distant deadline: genuinely off
        // track under the shared scheduleStatus logic.
        _quantitativeGoal(
          id: 'off-track',
          target: 100,
          current: 1,
          deadline: DateTime.now().add(const Duration(days: 60)),
        ),
      ];
      // Samuel's case: the "On Track" chip must not list the completed
      // goal next to the active one.
      final onTrack = GoalState(goals: goals, selectedFilter: 1);
      expect(onTrack.filteredGoals.map((goal) => goal.id), ['on-track']);

      final offTrack = GoalState(goals: goals, selectedFilter: 2);
      expect(offTrack.filteredGoals.map((goal) => goal.id), ['off-track']);

      // Completed goals have their own chip.
      final completed = GoalState(goals: goals, selectedFilter: 4);
      expect(completed.filteredGoals.map((goal) => goal.id), ['completed']);

      // Completed goals stay visible under "All" too.
      final all = GoalState(goals: goals);
      expect(
        all.filteredGoals.map((goal) => goal.id),
        containsAll(<String>['completed', 'on-track', 'off-track']),
      );
    });

    test('filter counts match the status shown on goal tiles', () {
      // Regression: the home summary previously used its own seconds-based
      // heuristic while tiles used the calendar-day scheduleStatus, so a
      // goal could read "Off track" on its tile while the summary counted
      // it as on track (this exact fixture reproduced that).
      final goal = Goal(
        id: 'drifting',
        title: 'Run 50 km',
        type: GoalType.quantitative,
        startDate: DateTime.now().subtract(const Duration(days: 4)),
        deadline: DateTime.now().add(const Duration(days: 25)),
        targetValue: 50,
        currentValue: 6,
        unit: 'km',
      );
      final state = GoalState(goals: [goal]);

      expect(state.scheduleStatus(goal), GoalScheduleStatus.offTrack);
      expect(state.goalsForFilter(2).map((g) => g.id), contains('drifting'));
      expect(state.goalsForFilter(1), isEmpty);
      expect(state.goalsForFilter(3), isEmpty);
    });
  });

  group('Summary counting', () {
    test('status buckets count only active goals', () {
      final state = GoalState(
        goals: [
          _quantitativeGoal(id: 'on-track', target: 10, current: 8),
          _quantitativeGoal(
            id: 'completed',
            target: 10,
            current: 10,
            status: GoalStatus.completed,
          ),
        ],
      );

      // Samuel's case: one active goal plus a completed one must read
      // "1 on track", not 2, and the completed goal lives in its own
      // bucket only.
      expect(state.countWithStatus(GoalScheduleStatus.onTrack), 1);
      expect(state.countWithStatus(GoalScheduleStatus.atRisk), 0);
      expect(state.countWithStatus(GoalScheduleStatus.offTrack), 0);
      expect(state.summaryCountedGoals.map((g) => g.id), ['on-track']);
      expect(state.completedGoals.map((g) => g.id), ['completed']);
    });

    test('a completed goal that is edited back to active counts again', () {
      final completed = _quantitativeGoal(
        id: 'reopened',
        target: 10,
        current: 10,
        status: GoalStatus.completed,
      );
      final done = GoalState(goals: [completed]);
      expect(done.countWithStatus(GoalScheduleStatus.onTrack), 0);

      final reopened = GoalState(
        goals: [completed.copyWith(status: GoalStatus.active, targetValue: 20)],
      );
      expect(reopened.countWithStatus(GoalScheduleStatus.onTrack), 1);
    });
  });

  group('Home dashboard', () {
    testWidgets('shows an empty state when there are no active goals', (
      tester,
    ) async {
      final cubit = GoalCubit(repository: InMemoryGoalRepository());
      await cubit.loadGoals();

      await tester.pumpWidget(_homeWithCubit(cubit));

      expect(find.text('No active goals yet.'), findsOneWidget);
      expect(find.text('0'), findsNWidgets(4));
      await cubit.close();
    });

    testWidgets('shows active goals and their real progress', (tester) async {
      final repository = InMemoryGoalRepository();
      repository.goals.add(
        _quantitativeGoal(id: 'active', target: 10, current: 5),
      );
      final cubit = GoalCubit(repository: repository);
      await cubit.loadGoals();

      await tester.pumpWidget(_homeWithCubit(cubit));

      expect(find.text('Test goal'), findsOneWidget);
      // One overall summary and one per-card percentage.
      expect(find.text('50%'), findsNWidgets(2));
      await cubit.close();
    });

    testWidgets('completed goal does not inflate the on-track count', (
      tester,
    ) async {
      final repository = InMemoryGoalRepository();
      repository.goals.addAll([
        _quantitativeGoal(id: 'active', target: 10, current: 5),
        _quantitativeGoal(
          id: 'completed',
          target: 10,
          current: 10,
          status: GoalStatus.completed,
        ),
      ]);
      final cubit = GoalCubit(repository: repository);
      await cubit.loadGoals();

      await tester.pumpWidget(_homeWithCubit(cubit));

      final overall = tester.widget<OverallText>(find.byType(OverallText));
      expect(overall.onTrackCount, 1);
      expect(overall.atRiskCount, 0);
      expect(overall.offTrackCount, 0);
      await cubit.close();
    });

    testWidgets('completed goals count only in the completed bucket', (
      tester,
    ) async {
      final repository = InMemoryGoalRepository();
      repository.goals.addAll([
        _quantitativeGoal(
          id: 'done',
          target: 10,
          current: 10,
          status: GoalStatus.completed,
        ),
      ]);
      final cubit = GoalCubit(repository: repository);
      await cubit.loadGoals();

      await tester.pumpWidget(_homeWithCubit(cubit));

      final overall = tester.widget<OverallText>(find.byType(OverallText));
      expect(overall.onTrackCount, 0);
      expect(overall.atRiskCount, 0);
      expect(overall.offTrackCount, 0);
      expect(overall.completedCount, 1);
      await cubit.close();
    });

    testWidgets('goals banner averages only active goals', (tester) async {
      final goals = [
        _quantitativeGoal(id: 'active', target: 10, current: 5),
        _quantitativeGoal(
          id: 'completed',
          target: 10,
          current: 10,
          status: GoalStatus.completed,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: GoalsBanner(goals: goals))),
      );

      // The completed goal counts in the completed figure, but the
      // average progress is the active goal's 50%, not a 75% blend.
      expect(find.text('1 completed • 50% average progress'), findsOneWidget);
    });

    testWidgets('does not show completed goals in active goals list', (
      tester,
    ) async {
      final repository = InMemoryGoalRepository();
      repository.goals.add(
        _quantitativeGoal(
          id: 'completed',
          target: 10,
          current: 10,
          status: GoalStatus.completed,
        ),
      );
      final cubit = GoalCubit(repository: repository);
      await cubit.loadGoals();

      await tester.pumpWidget(_homeWithCubit(cubit));

      expect(find.text('No active goals yet.'), findsOneWidget);
      await cubit.close();
    });
  });
}

Widget _homeWithCubit(GoalCubit cubit) {
  return MaterialApp(
    home: BlocProvider.value(value: cubit, child: const HomeBody()),
  );
}

Goal _quantitativeGoal({
  String id = 'goal-1',
  double target = 10,
  double current = 0,
  GoalStatus status = GoalStatus.active,
  DateTime? deadline,
}) {
  return Goal(
    id: id,
    title: 'Test goal',
    type: GoalType.quantitative,
    startDate: DateTime.now().subtract(const Duration(days: 1)),
    deadline: deadline,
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
