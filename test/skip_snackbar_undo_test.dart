import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trajectory/core/locale/localization_delegates.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/views/widgets/daily_actions_body.dart';
import 'package:trajectory/features/DailyActions/presentation/views/widgets/skip_action_flow.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/domain/models/daily_action.dart';
import 'package:trajectory/features/Goals/domain/models/daily_action_status.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';

/// Harness that mimics the real flow: the skip starts from a tile whose
/// widget is REMOVED by the reload the skip triggers, so the context the
/// snackbar captured is dead by the time "Undo skip" is tapped.
class _Harness extends StatefulWidget {
  const _Harness({super.key, required this.onTileContext});

  final ValueSetter<BuildContext> onTileContext;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  bool tileAlive = true;

  void removeTile() => setState(() => tileAlive = false);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (tileAlive)
          Builder(
            builder: (tileContext) {
              widget.onTileContext(tileContext);
              return const SizedBox(height: 8);
            },
          ),
        const Expanded(child: DailyActionsBody()),
      ],
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Regression: the skip snackbar's "Undo skip" captured the originating
  // tile's context. Skipping reloads the plan and unmounts that tile, so
  // tapping undo read cubits from a dead context and silently did
  // nothing. Both the Today screen and the goal-details screen call the
  // same changeActionSkip, which this exercises.
  testWidgets('undo from the skip snackbar works after its origin is gone', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final path = '/tmp/skip-snack-${DateTime.now().microsecondsSinceEpoch}.db';
    final db = GoalDatabase(databasePath: path);
    final gr = SqliteGoalRepository(database: db);
    final ar = SqliteDailyActionRepository(database: db);
    final gc = GoalCubit(repository: gr, actionRepository: ar);
    final ac = DailyActionCubit(goalRepository: gr, actionRepository: ar);
    addTearDown(() async {
      await gc.close();
      await ac.close();
      await db.close();
      if (File(path).existsSync()) File(path).deleteSync();
    });

    late DailyAction action;
    await tester.runAsync(() async {
      // Three slack days: skipping today never extends the deadline, so
      // the flow stays dialog-free.
      await gc.addGoal(
        Goal(
          id: 'g',
          title: 'Read',
          type: GoalType.quantitative,
          startDate: today,
          deadline: today.add(const Duration(days: 3)),
          targetValue: 2,
          unit: 'pages',
        ),
      );
      await ac.loadToday();
      expect(ac.state.errorMessage, isNull);
      action = ac.state.actions.firstWhere((a) => a.actionDate == today);
    });

    final harnessKey = GlobalKey<_HarnessState>();
    BuildContext? tileContext;
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<GoalCubit>.value(value: gc),
          BlocProvider<DailyActionCubit>.value(value: ac),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: appLocalizationsDelegates,
          home: Scaffold(
            body: _Harness(
              key: harnessKey,
              onTileContext: (ctx) => tileContext = ctx,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);

    // Skip from the tile's context - exactly what the real menu does.
    await tester.runAsync(() async {
      await changeActionSkip(tileContext!, action);
      await tester.pumpAndSettle();
    });
    expect(tester.takeException(), isNull);
    await tester.runAsync(() async {
      final rows = await ar.getForDate(today);
      expect(
        rows.any((a) => a.status == DailyActionStatus.skipped),
        isTrue,
        reason: 'the action is skipped before undo',
      );
    });
    expect(find.text('Undo skip'), findsOneWidget);

    // The reload removed the originating tile, like the real list does.
    harnessKey.currentState!.removeTile();
    await tester.pump();
    expect(tileContext!.mounted, isFalse);

    await tester.runAsync(() async {
      await tester.tap(find.text('Undo skip'));
      // The snackbar's onPressed does not return the flow's future, so
      // give the real-async undo chain event-loop turns before settling.
      await Future<void>.delayed(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
    });
    expect(tester.takeException(), isNull);

    await tester.runAsync(() async {
      final rows = await ar.getForDate(today);
      expect(
        rows.any((a) => a.status == DailyActionStatus.skipped),
        isFalse,
        reason: 'undo restored the action',
      );
    });
  });
}
