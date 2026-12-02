import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trajectory/core/locale/locale_cubit.dart';
import 'package:trajectory/core/locale/localization_delegates.dart';
import 'package:trajectory/core/theme/theme_cubit.dart';
import 'package:trajectory/core/widgets/summary_box_widget.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_banner.dart';
import 'package:trajectory/features/Home/presentation/views/widgets/home_body.dart';

/// Home and the Goals banner must read the same average. A habit with
/// nothing due yet has no rate (its tile shows a dash), so it is left out
/// of both instead of counting as 0% on Home.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late GoalCubit cubit;
  late GoalDatabase db;
  late String path;

  Future<void> seed(WidgetTester tester, {required bool withQuantity}) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final n = DateTime.now();
    final today = DateTime.utc(n.year, n.month, n.day);
    path = '/tmp/avg-${DateTime.now().microsecondsSinceEpoch}.db';
    db = GoalDatabase(databasePath: path);
    cubit = GoalCubit(
      repository: SqliteGoalRepository(database: db),
      actionRepository: SqliteDailyActionRepository(database: db),
    );
    addTearDown(() async {
      await cubit.close();
      await db.close();
      if (File(path).existsSync()) File(path).deleteSync();
    });
    await tester.runAsync(() async {
      final repo = SqliteGoalRepository(database: db);
      // Started today: nothing is due yet.
      await repo.saveGoal(
        Goal(
          id: 'habit',
          title: 'Habit',
          type: GoalType.recurring,
          startDate: today,
          endDate: today.add(const Duration(days: 10)),
          frequency: 1,
          period: GoalPeriod.daily,
        ),
      );
      if (withQuantity) {
        await repo.saveGoal(
          Goal(
            id: 'q',
            title: 'Pages',
            type: GoalType.quantitative,
            startDate: today,
            deadline: today.add(const Duration(days: 10)),
            targetValue: 10,
            currentValue: 5,
            unit: 'pages',
          ),
        );
      }
      await cubit.loadGoals();
    });
  }

  Widget app(Widget child) => MultiBlocProvider(
    providers: [
      BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
      BlocProvider<LocaleCubit>(create: (_) => LocaleCubit()),
      BlocProvider<GoalCubit>.value(value: cubit),
    ],
    child: MaterialApp(
      locale: const Locale('en'),
      supportedLocales: LocaleCubit.supported,
      localizationsDelegates: appLocalizationsDelegates,
      home: Scaffold(body: child),
    ),
  );

  testWidgets('a habit with nothing due does not drag Home below the banner', (
    tester,
  ) async {
    await seed(tester, withQuantity: true);
    expect(
      cubit.state.goals.firstWhere((g) => g.id == 'habit').showsAdherenceDash,
      isTrue,
    );
    await tester.pumpWidget(app(const HomeBody()));
    await tester.pump();
    final home = tester.widget<SummaryBox>(find.byType(SummaryBox));
    expect(home.progress, 0.5);
    expect(home.progressLabel, isNull);

    await tester.pumpWidget(app(GoalsBanner(goals: cubit.state.goals)));
    await tester.pump();
    expect(find.textContaining('50%'), findsOneWidget);
  });

  testWidgets('only no-due habits: Home shows a dash like the banner', (
    tester,
  ) async {
    await seed(tester, withQuantity: false);
    await tester.pumpWidget(app(const HomeBody()));
    await tester.pump();
    final home = tester.widget<SummaryBox>(find.byType(SummaryBox));
    expect(home.progressLabel, '—');

    await tester.pumpWidget(app(GoalsBanner(goals: cubit.state.goals)));
    await tester.pump();
    expect(find.textContaining('%'), findsNothing);
  });
}
