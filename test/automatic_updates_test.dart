import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/core/locale/localization_delegates.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_state.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_details_body.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_activity_chart.dart';
import 'daily_actions_widget_test.dart'
    show InMemoryGoalRepository, InMemoryDailyActionRepository;

void main() {
  test(
    'removing a goal clears actions and its planning feedback only',
    () async {
      final cubit = DailyActionCubit();
      addTearDown(cubit.close);
      cubit.emit(
        cubit.state.copyWith(
          infeasibleGoalIds: {'gone', 'kept'},
          shortfalls: const {
            'gone': PlanShortfall(goalId: 'gone', unplacedAmount: 1),
            'kept': PlanShortfall(goalId: 'kept', unplacedAmount: 2),
          },
          scheduleConflicts: const [
            ScheduleConflict(
              goalId: 'gone',
              goalTitle: 'Gone',
              unplacedUnits: 1,
              missingMinutes: 10,
              competingGoalTitles: [],
            ),
          ],
        ),
      );
      cubit.removeGoal('gone');
      expect(cubit.state.infeasibleGoalIds, {'kept'});
      expect(cubit.state.shortfalls.keys, ['kept']);
      expect(cubit.state.scheduleConflicts, isEmpty);
    },
  );

  testWidgets('detail activity updates on action-only state changes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final n = DateTime.now();
    final today = DateTime.utc(n.year, n.month, n.day);
    final g = Goal(
      id: 'g',
      title: 'Read',
      type: GoalType.quantitative,
      startDate: today,
      deadline: today.add(const Duration(days: 2)),
      targetValue: 9,
      unit: 'pages',
    );
    final gr = InMemoryGoalRepository()..goals.add(g);
    final ar = InMemoryDailyActionRepository(gr);
    final gc = GoalCubit(repository: gr, actionRepository: ar);
    final ac = DailyActionCubit(goalRepository: gr, actionRepository: ar);
    addTearDown(gc.close);
    addTearDown(ac.close);
    await gc.loadGoals();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        home: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: gc),
            BlocProvider.value(value: ac),
          ],
          child: const GoalsDetailsBody(goalId: 'g'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(GoalActivityChart), findsNothing);
    // Only the action repository and DailyActionCubit change. A goal row
    // need not change when its plan is moved or restored.
    await ar.save(
      DailyAction(
        id: 'a',
        goalId: 'g',
        actionDate: today,
        plannedValue: 3,
        unit: 'pages',
      ),
    );
    ac.emit(
      ac.state.copyWith(
        status: DailyActionStatusState.loaded,
        actions: await ar.getForDate(today),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(GoalActivityChart), findsOneWidget);
    expect(gc.state.goals.single.currentValue, 0);
  });
}
