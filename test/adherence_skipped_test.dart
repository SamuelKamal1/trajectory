import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/localization_delegates.dart';
import 'package:trajectory/l10n/app_localizations.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_state.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_banner.dart';

DateTime today() {
  final now = DateTime.now();
  return DateTime.utc(now.year, now.month, now.day);
}

DateTime day(int offset) => today().add(Duration(days: offset));

void main() {
  late File databaseFile;
  late GoalDatabase database;
  late SqliteGoalRepository goals;
  late SqliteDailyActionRepository actions;

  setUp(() {
    databaseFile = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}'
      'trajectory-adherence-${DateTime.now().microsecondsSinceEpoch}.db',
    );
    database = GoalDatabase(databasePath: databaseFile.path);
    goals = SqliteGoalRepository(database: database);
    actions = SqliteDailyActionRepository(database: database);
  });

  tearDown(() async {
    await database.close();
    if (databaseFile.existsSync()) await databaseFile.delete();
  });

  Future<List<DailyAction>> rows() => actions.getForGoal('h');

  Future<String> idOn(int offset) async =>
      (await rows()).firstWhere((a) => a.actionDate == day(offset)).id;

  /// A 1/Daily habit that started 3 days ago: sessions on -3, -2, -1.
  Future<Goal> seed({
    required Set<int> completed,
    Set<int> skipped = const {},
    DateTime? end,
  }) async {
    await goals.saveGoal(
      Goal(
        id: 'h',
        title: 'H',
        type: GoalType.recurring,
        startDate: day(-3),
        endDate: end,
        frequency: 1,
        period: GoalPeriod.daily,
      ),
    );
    await actions.generateMissing(
      GoalPlanningService()
          .planRecurring(
            goalId: 'h',
            startDate: day(-3),
            endDate: day(2),
            frequency: 1,
            period: GoalPeriod.daily,
          )
          .actions,
    );
    for (final d in completed) {
      await actions.complete(await idOn(d));
    }
    for (final d in skipped) {
      await actions.skip(await idOn(d));
    }
    await actions.markMissedBefore(today());
    return (await goals.getGoals()).single;
  }

  group('skipped sessions in the adherence rate', () {
    test('2 completed + 1 skipped is 100%', () async {
      final goal = await seed(completed: {-3, -2}, skipped: {-1});
      expect(goal.adherenceRate, 1.0);
      expect(goal.adherenceDueSessions, 2);
      expect(goal.progress, 1.0);
    });

    test('2 completed + 1 missed is still 2/3', () async {
      final goal = await seed(completed: {-3, -2});
      expect(goal.adherenceRate, closeTo(2 / 3, 0.001));
      expect(goal.adherenceDueSessions, 3);
    });

    test('1 completed + 1 skipped + 1 missed is 1/2', () async {
      final goal = await seed(completed: {-3}, skipped: {-2});
      expect(goal.adherenceRate, closeTo(0.5, 0.001));
      expect(goal.adherenceDueSessions, 2);
    });

    test(
      'every past session skipped shows no rate, like nothing due',
      () async {
        final goal = await seed(completed: {}, skipped: {-3, -2, -1});
        expect(goal.adherenceDueSessions, 0);
        expect(goal.showsAdherenceDash, isTrue);
        expect(goal.progress, 0);
      },
    );

    test(
      'a skipped session today is not before today and changes nothing',
      () async {
        await seed(completed: {-3, -2, -1});
        await actions.skip(await idOn(0));
        final goal = (await goals.getGoals()).single;
        expect(goal.adherenceRate, 1.0);
        expect(goal.adherenceDueSessions, 3);
      },
    );

    test('an ended habit keeps the real rate once completed', () async {
      final goal = await seed(completed: {-3, -2}, end: day(-1));
      expect(goal.adherenceRate, closeTo(2 / 3, 0.001));
    });

    test('2 completed + 1 skipped is On track, 2/3 is Off track', () async {
      const state = GoalState();
      final skippedGoal = await seed(completed: {-3, -2}, skipped: {-1});
      expect(state.scheduleStatus(skippedGoal), GoalScheduleStatus.onTrack);
      await actions.undo(await idOn(-2));
      final behind = (await goals.getGoals()).single;
      expect(state.scheduleStatus(behind), GoalScheduleStatus.offTrack);
    });
  });

  group('goals banner average', () {
    Goal quantity(double current) => Goal(
      id: 'q',
      title: 'Q',
      type: GoalType.quantitative,
      startDate: today(),
      deadline: day(10),
      targetValue: 10,
      currentValue: current,
      unit: 'pages',
    );

    Future<void> pumpBanner(WidgetTester tester, List<Goal> list) =>
        tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: GoalsBanner(goals: list)),
          ),
        );

    testWidgets('a skipped session lifts a habit to 100% in the average', (
      tester,
    ) async {
      late Goal habit;
      await tester.runAsync(() async {
        habit = await seed(completed: {-3, -2}, skipped: {-1});
      });
      await pumpBanner(tester, [habit, quantity(5)]);
      expect(find.text('0 completed • 75% average progress'), findsOneWidget);
    });

    testWidgets('a missed session still drags the average', (tester) async {
      late Goal habit;
      await tester.runAsync(() async {
        habit = await seed(completed: {-3, -2});
      });
      await pumpBanner(tester, [habit, quantity(5)]);
      expect(find.text('0 completed • 58% average progress'), findsOneWidget);
    });

    testWidgets('a fully skipped habit is left out of the average', (
      tester,
    ) async {
      late Goal habit;
      await tester.runAsync(() async {
        habit = await seed(completed: {}, skipped: {-3, -2, -1});
      });
      await pumpBanner(tester, [habit, quantity(5)]);
      expect(find.text('0 completed • 50% average progress'), findsOneWidget);
    });
  });

  group('quantity goal past its deadline', () {
    Goal quantity({required DateTime due, double current = 2}) => Goal(
      id: 'q',
      title: 'Q',
      type: GoalType.quantitative,
      startDate: day(-20),
      deadline: due,
      targetValue: 10,
      currentValue: current,
      unit: 'pages',
    );
    const state = GoalState();

    test('unfinished after the deadline is Off track, not At risk', () {
      expect(
        state.scheduleStatus(quantity(due: day(-1))),
        GoalScheduleStatus.offTrack,
      );
      expect(
        state.scheduleStatus(quantity(due: day(-5))),
        GoalScheduleStatus.offTrack,
      );
    });

    test('behind with the deadline today or within a week is At risk', () {
      expect(
        state.scheduleStatus(quantity(due: day(0))),
        GoalScheduleStatus.atRisk,
      );
      expect(
        state.scheduleStatus(quantity(due: day(7))),
        GoalScheduleStatus.atRisk,
      );
    });

    test('behind with more than a week left is Off track', () {
      expect(
        state.scheduleStatus(quantity(due: day(8))),
        GoalScheduleStatus.offTrack,
      );
    });

    test('a finished goal past its deadline is still Completed', () {
      expect(
        state.scheduleStatus(quantity(due: day(-1), current: 10)),
        GoalScheduleStatus.completed,
      );
    });

    test('on schedule is On track', () {
      expect(
        state.scheduleStatus(quantity(due: day(10), current: 9)),
        GoalScheduleStatus.onTrack,
      );
    });
  });
}
