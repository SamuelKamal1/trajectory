import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';

DateTime today() {
  final now = DateTime.now();
  return DateTime.utc(now.year, now.month, now.day);
}

DateTime day(int offset) => today().add(Duration(days: offset));

Goal habit({
  String title = 'Read',
  String description = '',
  DateTime? end,
  int frequency = 1,
  int startOffset = 0,
}) => Goal(
  id: 'h',
  title: title,
  description: description,
  type: GoalType.recurring,
  startDate: day(startOffset),
  endDate: end,
  frequency: frequency,
  period: GoalPeriod.daily,
);

/// The edit screen saves the goal and then asks the daily list to
/// recalculate it. Both steps must leave the sessions alone on a rename.
void main() {
  late File databaseFile;
  late GoalDatabase database;
  late SqliteGoalRepository goals;
  late SqliteDailyActionRepository actions;
  late GoalCubit goalCubit;
  late DailyActionCubit dailyCubit;

  setUp(() {
    databaseFile = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}'
      'trajectory-rename-${DateTime.now().microsecondsSinceEpoch}.db',
    );
    database = GoalDatabase(databasePath: databaseFile.path);
    goals = SqliteGoalRepository(database: database);
    actions = SqliteDailyActionRepository(database: database);
    goalCubit = GoalCubit(repository: goals, actionRepository: actions);
    dailyCubit = DailyActionCubit(
      goalRepository: goals,
      actionRepository: actions,
    );
  });

  tearDown(() async {
    await database.close();
    if (databaseFile.existsSync()) await databaseFile.delete();
  });

  Future<List<String>> snapshot() async => [
    for (final a in await actions.getForGoal('h')) '${a.id}|${a.status.value}',
  ];

  Future<void> rename(Goal edited) async {
    await goalCubit.updateGoal(edited);
    final saved = goalCubit.state.goals.firstWhere((g) => g.id == 'h');
    await dailyCubit.recalculateGoal(saved);
  }

  final cases = <String, Goal Function()>{
    '1/Daily ongoing': () => habit(),
    '1/Daily ending in 10 days': () => habit(end: day(10)),
    '2/Daily ongoing, started 5 days ago': () =>
        habit(frequency: 2, startOffset: -5),
  };

  for (final entry in cases.entries) {
    for (final state in ['completed', 'skipped']) {
      test(
        'renaming ${entry.key} after $state today adds no session',
        () async {
          final goal = entry.value();
          await goalCubit.addGoal(goal);
          final first = (await actions.getForGoal(
            'h',
          )).firstWhere((a) => a.actionDate == today());
          state == 'completed'
              ? await actions.complete(first.id)
              : await actions.skip(first.id);
          final before = await snapshot();

          await rename(goal.copyWith(title: 'Renamed'));

          expect(await snapshot(), before);
        },
      );
    }

    test('renaming ${entry.key} with nothing done changes no rows', () async {
      final goal = entry.value();
      await goalCubit.addGoal(goal);
      final before = await snapshot();
      await rename(goal.copyWith(title: 'Renamed'));
      expect(await snapshot(), before);
    });
  }

  test(
    'editing the notes or category after completing adds no session',
    () async {
      final goal = habit();
      await goalCubit.addGoal(goal);
      await actions.complete((await actions.getForGoal('h')).first.id);
      final before = await snapshot();

      await rename(goal.copyWith(description: 'new notes'));
      await rename(goal.copyWith(category: 'Health'));

      expect(await snapshot(), before);
    },
  );

  test('a frequency change after completing still starts tomorrow', () async {
    await goalCubit.addGoal(habit());
    final first = (await actions.getForGoal('h')).first;
    await actions.complete(first.id);

    await rename(habit(frequency: 2));

    final all = await actions.getForGoal('h');
    expect(all.where((a) => a.actionDate == today()).length, 1);
    expect(all.where((a) => a.actionDate == day(1)).length, 2);
  });
}
