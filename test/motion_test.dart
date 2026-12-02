import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/motion/animated_children.dart';
import 'package:trajectory/core/motion/animated_progress.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/views/widgets/daily_actions_body.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';

Widget host(Widget child, {bool reduce = false}) => MaterialApp(
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
      child: Scaffold(body: child),
    ),
  ),
);

Widget list(List<String> ids) => AnimatedChildren(
  builder: (context, items) => ListView(children: items),
  children: [
    for (final id in ids)
      SizedBox(key: AnimatedItemKey(id), height: 50, child: Text(id)),
  ],
);

void main() {
  group('AnimatedChildren', () {
    testWidgets('a removed row collapses for a moment, then is gone', (
      tester,
    ) async {
      await tester.pumpWidget(host(list(['a', 'b', 'c'])));
      await tester.pumpWidget(host(list(['a', 'c'])));
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.text('b'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('b'), findsNothing);
      expect(find.text('a'), findsOneWidget);
      expect(find.text('c'), findsOneWidget);
    });

    testWidgets('a leaving row cannot be tapped', (tester) async {
      var taps = 0;
      Widget row(List<String> ids) => AnimatedChildren(
        builder: (context, items) => ListView(children: items),
        children: [
          for (final id in ids)
            GestureDetector(
              key: AnimatedItemKey(id),
              onTap: () => taps++,
              child: SizedBox(height: 50, child: Text(id)),
            ),
        ],
      );
      await tester.pumpWidget(host(row(['a', 'b'])));
      await tester.pumpWidget(host(row(['a'])));
      await tester.pump(const Duration(milliseconds: 20));
      await tester.tap(find.text('b'), warnIfMissed: false);
      expect(taps, 0);
      await tester.pumpAndSettle();
    });

    testWidgets('a row added later fades in; first build does not animate', (
      tester,
    ) async {
      await tester.pumpWidget(host(list(['a'])));
      expect(find.byType(Opacity), findsNothing);
      await tester.pumpWidget(host(list(['a', 'b'])));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('b'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('b'), findsOneWidget);
    });

    testWidgets(
      'a leaving row stays under its neighbour when a row appears above',
      (tester) async {
        Widget l(bool extra, List<String> ids) => AnimatedChildren(
          builder: (context, items) => ListView(children: items),
          children: [
            const SizedBox(height: 20, child: Text('header')),
            if (extra) const SizedBox(height: 40, child: Text('section')),
            for (final id in ids)
              SizedBox(key: AnimatedItemKey(id), height: 50, child: Text(id)),
          ],
        );
        await tester.pumpWidget(host(l(false, ['a', 'b', 'c'])));
        final before = tester.getTopLeft(find.text('b')).dy;
        // The last row leaves and a section appears above it at once.
        await tester.pumpWidget(host(l(true, ['a', 'b'])));
        final shifted = before + 40;
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 25));
          // The row above the leaving one never moves except for the
          // section's own 40 px.
          expect(tester.getTopLeft(find.text('b')).dy, shifted);
        }
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(find.text('b')).dy, shifted);
      },
    );

    testWidgets('the first rows to arrive are not animated', (tester) async {
      await tester.pumpWidget(host(list([])));
      await tester.pumpWidget(host(list(['a', 'b'])));
      expect(find.text('a'), findsOneWidget);
      expect(find.text('b'), findsOneWidget);
    });

    testWidgets('reduced motion removes rows at once', (tester) async {
      await tester.pumpWidget(host(list(['a', 'b']), reduce: true));
      await tester.pumpWidget(host(list(['a']), reduce: true));
      expect(find.text('b'), findsNothing);
    });

    testWidgets('a big change (reload) is not animated', (tester) async {
      await tester.pumpWidget(host(list(['a', 'b', 'c', 'd', 'e'])));
      await tester.pumpWidget(host(list(['z'])));
      expect(find.text('a'), findsNothing);
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.text('z'), findsOneWidget);
    });

    testWidgets('unkeyed children are never animated', (tester) async {
      Widget l(bool show) => AnimatedChildren(
        builder: (context, items) => ListView(children: items),
        children: [if (show) const Text('plain'), const Text('x')],
      );
      await tester.pumpWidget(host(l(true)));
      await tester.pumpWidget(host(l(false)));
      expect(find.text('plain'), findsNothing);
    });
  });

  group('AnimatedProgress', () {
    Widget bar(double v, {bool reduce = false}) => host(
      AnimatedProgress(
        value: v,
        builder: (context, value) => Text('v=${value.toStringAsFixed(3)}'),
      ),
      reduce: reduce,
    );

    testWidgets('shows the real value on first build and settles exactly', (
      tester,
    ) async {
      await tester.pumpWidget(bar(0.4));
      expect(find.text('v=0.400'), findsOneWidget);
      await tester.pumpWidget(bar(0.9));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('v=0.900'), findsNothing);
      await tester.pumpAndSettle();
      expect(find.text('v=0.900'), findsOneWidget);
    });

    testWidgets('reduced motion jumps straight to the value', (tester) async {
      await tester.pumpWidget(bar(0.4, reduce: true));
      await tester.pumpWidget(bar(0.9, reduce: true));
      await tester.pump();
      expect(find.text('v=0.900'), findsOneWidget);
    });
  });

  group('Daily actions list', () {
    late GoalDatabase db;
    late File file;
    late GoalCubit goals;
    late DailyActionCubit actions;

    setUp(() async {
      file = File(
        '${Directory.systemTemp.path}${Platform.pathSeparator}'
        'trajectory-motion-${DateTime.now().microsecondsSinceEpoch}.db',
      );
      db = GoalDatabase(databasePath: file.path);
      final gr = SqliteGoalRepository(database: db);
      final ar = SqliteDailyActionRepository(database: db);
      goals = GoalCubit(repository: gr, actionRepository: ar);
      actions = DailyActionCubit(goalRepository: gr, actionRepository: ar);
      final n = DateTime.now();
      final today = DateTime.utc(n.year, n.month, n.day);
      for (final t in ['One', 'Two', 'Three']) {
        await goals.addGoal(
          Goal(
            id: t,
            title: t,
            type: GoalType.recurring,
            startDate: today,
            endDate: today.add(const Duration(days: 5)),
            frequency: 1,
            period: GoalPeriod.daily,
          ),
        );
      }
      await goals.loadGoals();
      await actions.loadToday();
    });

    tearDown(() async {
      await goals.close();
      await actions.close();
      await db.close();
      if (file.existsSync()) await file.delete();
    });

    Future<void> pumpBody(WidgetTester tester, {bool reduce = false}) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData().copyWith(
              size: const Size(400, 900),
              disableAnimations: reduce,
            ),
            child: MultiBlocProvider(
              providers: [
                BlocProvider.value(value: goals),
                BlocProvider.value(value: actions),
              ],
              child: const Scaffold(body: DailyActionsBody()),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    Future<List<String>> rows() async => [
      for (final a in await SqliteDailyActionRepository(
        database: db,
      ).getForGoal('One'))
        '${a.id}|${a.status.value}|${a.plannedValue}',
    ];

    testWidgets('completing keeps the same data with or without motion', (
      tester,
    ) async {
      await pumpBody(tester);
      final id = actions.state.actions.firstWhere((a) => a.goalId == 'One').id;
      await tester.runAsync(() => actions.completeAction(id));
      await tester.pump(const Duration(milliseconds: 50));
      // The state is already final while the row is still leaving.
      expect(
        actions.state.actions.firstWhere((a) => a.id == id).status,
        DailyActionStatus.completed,
      );
      expect(find.text('One'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('One'), findsNothing);
      expect(find.text('Two'), findsOneWidget);
      expect(find.text('Three'), findsOneWidget);
      final animated = await tester.runAsync(rows);

      // Same steps with motion reduced: identical stored rows.
      await tester.runAsync(() => actions.undoAction(id));
      await tester.pumpAndSettle();
      await pumpBody(tester, reduce: true);
      await tester.runAsync(() => actions.completeAction(id));
      await tester.pump();
      expect(find.text('One'), findsNothing);
      expect(await tester.runAsync(rows), animated);
    });
  });
}
