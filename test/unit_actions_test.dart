import 'package:trajectory/features/Goals/domain/domain.dart';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/Goals/domain/services/unit_action_splitter.dart';

void main() {
  late GoalDatabase db;
  late SqliteGoalRepository gr;
  late SqliteDailyActionRepository ar;
  late GoalCubit gc;
  late DailyActionCubit ac;
  late String path;
  final now = DateTime.now();
  final today = DateTime.utc(now.year, now.month, now.day);
  Goal goal({String unit = 'pages', double target = 10, int days = 0}) => Goal(
    id: 'g',
    title: 'قراءة',
    type: GoalType.quantitative,
    startDate: today,
    deadline: today.add(Duration(days: days)),
    targetValue: target,
    unit: unit,
  );
  setUp(() {
    path = '/tmp/units-${DateTime.now().microsecondsSinceEpoch}.db';
    db = GoalDatabase(databasePath: path);
    gr = SqliteGoalRepository(database: db);
    ar = SqliteDailyActionRepository(database: db);
    gc = GoalCubit(repository: gr, actionRepository: ar);
    ac = DailyActionCubit(goalRepository: gr, actionRepository: ar);
  });
  tearDown(() async {
    await gc.close();
    await ac.close();
    await db.close();
    if (File(path).existsSync()) File(path).deleteSync();
  });
  test(
    'ten pages are ten persistent separately completable actions, stable after reload',
    () async {
      await gc.addGoal(goal());
      await ac.loadToday();
      expect(ac.state.actions.length, 10);
      expect(ac.state.actions.every((a) => a.plannedValue == 1), true);
      final ids = ac.state.actions.map((a) => a.id).toSet();
      await ac.completeAction(ac.state.actions.first.id);
      await ac.loadToday();
      expect(ac.state.actions.length, 10);
      expect(ac.state.actions.map((a) => a.id).toSet(), ids);
      expect((await gr.getGoals()).single.currentValue, 1);
      expect(
        ac.state.actions
            .where((a) => a.status == DailyActionStatus.planned)
            .length,
        9,
      );
      await ac.undoAction(ids.first);
      await ac.loadToday();
      expect(ac.state.actions.length, 10);
      expect((await gr.getGoals()).single.currentValue, 0);
    },
  );
  test(
    'skip closes only one page, does not retire other today pages',
    () async {
      await gc.addGoal(goal(days: 1));
      await ac.loadToday();
      final id = ac.state.actions.first.id;
      await ac.skipAction(id);
      await ac.loadToday();
      expect((await ar.getById(id))!.status, DailyActionStatus.skipped);
      expect(
        ac.state.actions
            .where((a) => a.status == DailyActionStatus.planned)
            .length,
        4,
      );
      expect(
        (await ar.getForGoal('g'))
            .where((a) => a.actionDate.isAfter(today))
            .fold<double>(0, (s, a) => s + a.plannedValue),
        6,
      );
    },
  );
  test(
    'distance stays one action; countable fraction preserves total',
    () async {
      await gc.addGoal(goal(unit: 'km', target: 2.5));
      await ac.loadToday();
      expect(ac.state.actions.length, 1);
      expect(ac.state.actions.single.plannedValue, 2.5);
      await gr.deleteGoal('g');
      await gc.addGoal(goal(target: 2.5));
      await ac.loadToday();
      expect(ac.state.actions.map((a) => a.plannedValue).toList()..sort(), [
        .5,
        1,
        1,
      ]);
    },
  );
  test(
    'completed aggregate history is never rewritten by unit migration',
    () async {
      await gr.saveGoal(goal());
      await ar.save(
        DailyAction(
          id: 'old',
          goalId: 'g',
          actionDate: today,
          plannedValue: 10,
          unit: 'pages',
          status: DailyActionStatus.completed,
          completedValue: 10,
          progressCredit: 10,
        ),
      );
      final database = await db.database;
      await database.transaction(splitPendingUnitActions);
      final a = (await ar.getForGoal('g')).single;
      expect(a.id, 'old');
      expect(a.plannedValue, 10);
      expect(a.progressCredit, 10);
    },
  );
  test('unrecognized units are not guessed to be countable', () {
    expect(isCountableUnit('custom score'), false);
    expect(isCountableUnit('minutes'), false);
    expect(isCountableUnit('أسئلة'), true);
  });
}
