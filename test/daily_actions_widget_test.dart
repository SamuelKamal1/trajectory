import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/views/widgets/daily_actions_body.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';

DateTime fixtureToday() {
  final now = DateTime.now();
  return DateTime.utc(now.year, now.month, now.day);
}

void main() {
  late InMemoryGoalRepository goalRepository;
  late InMemoryDailyActionRepository actionRepository;
  late GoalCubit goalCubit;
  late DailyActionCubit actionCubit;

  setUp(() async {
    goalRepository = InMemoryGoalRepository();
    actionRepository = InMemoryDailyActionRepository(goalRepository);
    goalRepository.goals.add(
      Goal(
        id: 'goal-1',
        title: 'Read today',
        type: GoalType.quantitative,
        startDate: fixtureToday(),
        deadline: fixtureToday(),
        targetValue: 4,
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

  testWidgets('renders and completes generated actions on a small screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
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

    // The behind-schedule notice makes the body taller than the small
    // test viewport, and the ListView builds children lazily, so scroll
    // the goal header into view before asserting on it.
    await tester.scrollUntilVisible(
      find.text('Read today'),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text('Read today'), findsOneWidget);
    expect(find.text('0 of 1 complete'), findsOneWidget);

    await tester.ensureVisible(find.byType(Checkbox));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('1 of 1 complete'), findsOneWidget);
  });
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

class InMemoryDailyActionRepository implements DailyActionRepository {
  @override
  Future<List<DailyAction>> getForGoal(String goalId) async {
    final all = await getForDateRange(DateTime.utc(2000), DateTime.utc(2100));
    return all.where((action) => action.goalId == goalId).toList();
  }

  @override
  Future<int> deleteForGoal(String goalId) async {
    throw UnimplementedError('Not needed by these tests');
  }

  InMemoryDailyActionRepository(this.goalRepository);

  final InMemoryGoalRepository goalRepository;
  final actions = <DailyAction>[];

  @override
  Future<List<DailyAction>> getForDate(DateTime date) async {
    return getForDateRange(date, date);
  }

  @override
  Future<List<DailyAction>> getForDateRange(
    DateTime startDate,
    DateTime endDate,
  ) async {
    final start = _date(startDate);
    final end = _date(endDate);
    return actions
        .where(
          (action) =>
              !action.actionDate.isBefore(start) &&
              !action.actionDate.isAfter(end),
        )
        .toList();
  }

  @override
  Future<DailyAction?> getById(String id) async {
    for (final action in actions) {
      if (action.id == id) {
        return action;
      }
    }
    return null;
  }

  @override
  Future<void> save(DailyAction action) async => actions.add(action);

  @override
  Future<void> update(DailyAction action) async {
    final index = actions.indexWhere((item) => item.id == action.id);
    actions[index] = action;
  }

  @override
  Future<void> delete(String id) async {
    actions.removeWhere((action) => action.id == id);
  }

  @override
  Future<int> generateMissing(Iterable<DailyAction> planned) async {
    var inserted = 0;
    for (final action in planned) {
      if (actions.any(
        (existing) =>
            existing.goalId == action.goalId &&
            existing.actionDate == action.actionDate,
      )) {
        continue;
      }
      actions.add(action);
      inserted++;
    }
    return inserted;
  }

  @override
  Future<void> replaceFuture(
    String goalId,
    DateTime fromDate,
    Iterable<DailyAction> planned,
  ) async {
    actions.removeWhere(
      (action) =>
          action.goalId == goalId &&
          !action.actionDate.isBefore(_date(fromDate)) &&
          action.status != DailyActionStatus.completed,
    );
    await generateMissing(planned);
  }

  @override
  Future<int> markMissedBefore(DateTime date) async => 0;

  @override
  Future<int> countBefore(DateTime date) async {
    final cutoff = _date(date);
    return actions.where((action) => action.actionDate.isBefore(cutoff)).length;
  }

  @override
  Future<void> complete(String id, {DateTime? completedAt}) async {
    final action = (await getById(id))!;
    await update(action.complete(completedAt: completedAt));
    await _adjustGoal(action.goalId, action.plannedValue);
  }

  @override
  Future<void> undo(String id) async {
    final action = (await getById(id))!;
    await update(action.undo());
    await _adjustGoal(action.goalId, -action.completedValue);
  }

  @override
  Future<void> skip(String id) async {
    final action = (await getById(id))!;
    await update(action.skip());
  }

  Future<void> _adjustGoal(String goalId, double delta) async {
    final goal = goalRepository.goals.singleWhere((item) => item.id == goalId);
    await goalRepository.saveGoal(
      goal.copyWith(currentValue: goal.currentValue + delta),
    );
  }

  DateTime _date(DateTime value) {
    return DateTime.utc(value.year, value.month, value.day);
  }
}
