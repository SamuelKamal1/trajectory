import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trajectory/core/locale/locale_cubit.dart';
import 'package:trajectory/core/theme/theme_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_completion_listener.dart';
import 'package:trajectory/core/locale/localization_delegates.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';

class _FakeGoalRepository implements GoalRepository {
  _FakeGoalRepository(this.goals);

  List<Goal> goals;

  @override
  Future<List<Goal>> getGoals() async => goals;

  @override
  Future<void> saveGoal(Goal goal) async {
    goals = [
      for (final g in goals)
        if (g.id == goal.id) goal else g,
      if (!goals.any((g) => g.id == goal.id)) goal,
    ];
  }

  @override
  Future<void> deleteGoal(String id) async {
    goals = goals.where((g) => g.id != id).toList();
  }
}

class _FakeActionRepository implements DailyActionRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final now = DateTime.now();
  final today = DateTime.utc(now.year, now.month, now.day);

  Goal goal({GoalStatus status = GoalStatus.active}) => Goal(
    id: 'g',
    title: 'قراءة',
    type: GoalType.quantitative,
    startDate: today,
    deadline: today,
    targetValue: 1,
    currentValue: status == GoalStatus.completed ? 1 : 0,
    unit: 'pages',
    status: status,
  );

  Future<void> pump(
    WidgetTester tester, {
    required GoalCubit gc,
    required DailyActionCubit ac,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
          BlocProvider<LocaleCubit>(create: (_) => LocaleCubit()),
          BlocProvider<GoalCubit>.value(value: gc),
          BlocProvider<DailyActionCubit>.value(value: ac),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: LocaleCubit.supported,
          localizationsDelegates: appLocalizationsDelegates,
          home: const GoalCompletionListener(child: Scaffold()),
        ),
      ),
    );
    await tester.pump();
  }

  (GoalCubit, DailyActionCubit, _FakeGoalRepository) cubits(_FakeGoalRepository? repo) {
    final goals = repo ?? _FakeGoalRepository([]);
    final actions = _FakeActionRepository();
    return (
      GoalCubit(repository: goals, actionRepository: actions),
      DailyActionCubit(goalRepository: goals, actionRepository: actions),
      goals,
    );
  }

  testWidgets('a goal completing shows the dialog once, keep dismisses', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final repo = _FakeGoalRepository([goal()]);
    final (gc, ac, _) = cubits(repo);
    addTearDown(gc.close);
    addTearDown(ac.close);
    await gc.loadGoals();
    await pump(tester, gc: gc, ac: ac);
    expect(find.text('الهدف اكتمل 🎉'), findsNothing);

    repo.goals = [goal(status: GoalStatus.completed)];
    await gc.loadGoals();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('الهدف اكتمل 🎉'), findsOneWidget);
    expect(find.text('سيبه مكتمل'), findsOneWidget);
    // Archiving was retired: the dialog only keeps or deletes.
    expect(find.text('أرشفة'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('سيبه مكتمل'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('الهدف اكتمل 🎉'), findsNothing);
    expect(gc.state.goals.single.status, GoalStatus.completed);
  });

  testWidgets('delete asks for confirmation and removes the goal', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final repo = _FakeGoalRepository([goal()]);
    final (gc, ac, _) = cubits(repo);
    addTearDown(gc.close);
    addTearDown(ac.close);
    ac.emit(ac.state.copyWith(
      actions: [DailyAction(id: 'old', goalId: 'g', actionDate: today,
        plannedValue: 1, unit: 'pages')],
      infeasibleGoalIds: {'g'},
      shortfalls: const {'g': PlanShortfall(goalId: 'g', unplacedAmount: 1)},
    ));
    await gc.loadGoals();
    await pump(tester, gc: gc, ac: ac);

    repo.goals = [goal(status: GoalStatus.completed)];
    await gc.loadGoals();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.widgetWithText(TextButton, 'حذف الهدف'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // Confirmation step before anything is deleted.
    expect(find.text('إلغاء'), findsOneWidget);
    expect(repo.goals, isNotEmpty);
    await tester.tap(find.widgetWithText(FilledButton, 'حذف الهدف'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(repo.goals, isEmpty);
    expect(gc.state.goals, isEmpty);
    expect(ac.state.actions, isEmpty);
    expect(ac.state.shortfalls, isEmpty);
    expect(ac.state.infeasibleGoalIds, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a goal already completed before mounting stays quiet', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final repo = _FakeGoalRepository([goal(status: GoalStatus.completed)]);
    final (gc, ac, _) = cubits(repo);
    addTearDown(gc.close);
    addTearDown(ac.close);
    await gc.loadGoals();
    await pump(tester, gc: gc, ac: ac);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('الهدف اكتمل 🎉'), findsNothing);
  });
}
