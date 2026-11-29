import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/views/widgets/daily_actions_body.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/l10n/app_localizations.dart';

/// Regression for the "moved to tomorrow" screens: Daily Actions and the goal
/// details page must show the same list, the counter must ignore rescheduled
/// rows, and the moved amount is explained on the goal details page.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime.now();
  final today = DateTime.utc(now.year, now.month, now.day);

  setUpAll(() async {
    Future<void> load(String fam, String path) async {
      final b = await File(path).readAsBytes();
      await (FontLoader(
        fam,
      )..addFont(Future.value(ByteData.sublistView(b)))).load();
    }

    await load('Roboto', 'test/fonts/Roboto.ttf');
    await load('Ahem', 'test/fonts/Roboto.ttf');
  });

  testWidgets(
    'planned-time panel is renamed and shows minutes moved to later',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(540, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final path = '/tmp/moved-${DateTime.now().microsecondsSinceEpoch}.db';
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

      await tester.runAsync(() async {
        await gr.saveGoal(
          Goal(
            id: 'c',
            title: 'C# Course',
            type: GoalType.quantitative,
            startDate: today.subtract(const Duration(days: 10)),
            deadline: today.add(const Duration(days: 9)),
            targetValue: 47,
            currentValue: 10,
            unit: 'lesson',
            splitUnits: true,
            dailyCap: 4,
            minutesPerUnit: 30,
          ),
        );
        await gc.loadGoals();
        await ac.loadToday();
        final first = ac.state.actions.firstWhere((a) => a.actionDate == today);
        await ac.completeAction(first.id);
        final sql = await db.database;
        await sql.insert('app_settings', {
          'key': 'daily_minutes',
          'value': '60',
        });
        await ac.postponeLowPriorityForToday();
        // Same outcome as Samuel's phone: 1 completed, 3 rescheduled.
        final statuses = ac.state.actions
            .where((a) => a.actionDate == today)
            .map((a) => a.status.name)
            .toList();
        expect(statuses.where((s) => s == 'rescheduled').length, 3);
      });

      Widget app(Widget home) => MaterialApp(
        theme: ThemeData(fontFamily: 'Roboto'),
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: MultiBlocProvider(
          providers: [
            BlocProvider<GoalCubit>.value(value: gc),
            BlocProvider<DailyActionCubit>.value(value: ac),
          ],
          child: home,
        ),
      );

      await tester.pumpWidget(app(const Scaffold(body: DailyActionsBody())));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text("Today’s time and priorities"));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Planned time today'), findsOneWidget);
      expect(find.text('Estimated known time'), findsNothing);
      // 1 completed lesson stays (30 min); 3 postponed lessons = 90 min.
      expect(find.text('30 minutes'), findsOneWidget);
      expect(find.text('Moved to later'), findsOneWidget);
      expect(find.text('90 minutes'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
    },
  );
}
