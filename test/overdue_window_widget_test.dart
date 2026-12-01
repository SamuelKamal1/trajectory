import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/views/widgets/daily_actions_body.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';

import 'daily_actions_widget_test.dart'
    show InMemoryGoalRepository, InMemoryDailyActionRepository;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late InMemoryGoalRepository goalRepository;
  late InMemoryDailyActionRepository actionRepository;
  late GoalCubit goalCubit;
  late DailyActionCubit actionCubit;

  setUp(() async {
    goalRepository = InMemoryGoalRepository();
    actionRepository = InMemoryDailyActionRepository(goalRepository);
    goalRepository.goals.add(
      Goal(
        id: 'goal-old',
        title: 'Long goal',
        type: GoalType.quantitative,
        startDate: DateTime.now().subtract(const Duration(days: 40)),
        deadline: DateTime.now().add(const Duration(days: 10)),
        targetValue: 500,
        unit: 'pages',
      ),
    );
    goalCubit = GoalCubit(repository: goalRepository);
    await goalCubit.loadGoals();
    actionCubit = DailyActionCubit(
      actionRepository: actionRepository,
      goalRepository: goalRepository,
    );
    await actionCubit.loadToday();
  });

  tearDown(() async {
    await goalCubit.close();
    await actionCubit.close();
  });

  Future<void> pumpBody(WidgetTester tester) async {
    tester.view.physicalSize = const Size(480, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: goalCubit),
            BlocProvider.value(value: actionCubit),
          ],
          child: const Scaffold(body: DailyActionsBody()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'older overdue actions stay reachable through the show-older button',
    (tester) async {
      await pumpBody(tester);

      // The initial window shows only the recent overdue actions and offers
      // to load older ones instead of hiding them.
      final button = find.text('Show older overdue actions');
      await tester.scrollUntilVisible(button, 120);
      // scrollUntilVisible stops as soon as the label's edge enters the
      // viewport, which can leave its centre under the clipped bottom edge.
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(button, findsOneWidget);
      final initialCount = actionCubit.state.actions.length;
      final oldestLoaded = actionCubit.state.actions
          .map((action) => action.actionDate)
          .reduce((a, b) => a.isBefore(b) ? a : b);
      expect(
        oldestLoaded.isBefore(
          DateTime.now().subtract(const Duration(days: 40)),
        ),
        isFalse,
      );

      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(actionCubit.state.actions.length, greaterThan(initialCount));

      // Extending twice covers the full 40-day history, so the button
      // disappears once nothing older remains.
      await tester.scrollUntilVisible(button, 120);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('Show older overdue actions'), findsNothing);
      final finalOldest = actionCubit.state.actions
          .map((action) => action.actionDate)
          .reduce((a, b) => a.isBefore(b) ? a : b);
      expect(
        finalOldest.isBefore(DateTime.now().subtract(const Duration(days: 39))),
        isTrue,
      );
    },
  );
}
