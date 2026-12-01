import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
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

Goal habit({DateTime? end, int frequency = 1, String title = 'Read'}) => Goal(
  id: 'habit-1',
  title: title,
  type: GoalType.recurring,
  startDate: today(),
  endDate: end,
  frequency: frequency,
  period: GoalPeriod.daily,
);

void main() {
  late File databaseFile;
  late GoalDatabase database;
  late SqliteDailyActionRepository actions;
  late GoalCubit cubit;

  setUp(() {
    databaseFile = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}'
      'trajectory-closed-${DateTime.now().microsecondsSinceEpoch}.db',
    );
    database = GoalDatabase(databasePath: databaseFile.path);
    actions = SqliteDailyActionRepository(database: database);
    cubit = GoalCubit(
      repository: SqliteGoalRepository(database: database),
      actionRepository: actions,
    );
  });

  tearDown(() async {
    await database.close();
    if (databaseFile.existsSync()) await databaseFile.delete();
  });

  Future<List<DailyAction>> on(int offset) async =>
      (await actions.getForGoal('habit-1'))
          .where((a) => a.actionDate == day(offset))
          .toList();

  Future<void> completeToday() async =>
      actions.complete((await on(0)).first.id);

  group('editing an ongoing habit after today is closed', () {
    test(
      'saving a title edit after completing adds no second session',
      () async {
        await cubit.addGoal(habit());
        await completeToday();

        await cubit.updateGoal(habit(title: 'Read more'));

        final todayRows = await on(0);
        expect(todayRows.length, 1);
        expect(todayRows.single.status, DailyActionStatus.completed);
        expect((await on(1)).length, 1);
      },
    );

    test('saving twice still leaves one session today', () async {
      await cubit.addGoal(habit());
      await completeToday();
      await cubit.updateGoal(habit(title: 'a'));
      await cubit.updateGoal(habit(title: 'b'));
      expect((await on(0)).length, 1);
    });

    test('a frequency change after completing starts tomorrow', () async {
      await cubit.addGoal(habit());
      await completeToday();

      await cubit.updateGoal(habit(frequency: 2));

      expect((await on(0)).length, 1);
      expect((await on(1)).length, 2);
      expect((await on(60)).length, 2);
    });

    test('a skipped session also closes today for an edit', () async {
      await cubit.addGoal(habit());
      await actions.skip((await on(0)).first.id);

      await cubit.updateGoal(habit(title: 'Read more'));

      final todayRows = await on(0);
      expect(todayRows.length, 1);
      expect(todayRows.single.status, DailyActionStatus.skipped);
    });

    test('with nothing done today an edit still replans today', () async {
      await cubit.addGoal(habit());

      await cubit.updateGoal(habit(frequency: 2));

      expect((await on(0)).length, 2);
      expect((await on(1)).length, 2);
    });

    test('the window still reaches 90 days after such an edit', () async {
      await cubit.addGoal(habit());
      await completeToday();
      await cubit.updateGoal(habit(title: 'Read more'));
      final all = await actions.getForGoal('habit-1');
      expect(all.last.actionDate, day(90));
    });

    test('a habit with an end date is unchanged by the rule', () async {
      await cubit.addGoal(habit(end: day(30)));
      await completeToday();
      await cubit.updateGoal(habit(end: day(30), title: 'Read more'));
      expect((await on(0)).length, 1);
    });
  });
}
