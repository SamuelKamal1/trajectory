import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trajectory/core/locale/localization_delegates.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/views/widgets/daily_actions_body.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_state.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_details_body.dart';
import 'package:trajectory/l10n/app_localizations.dart';
import 'daily_actions_widget_test.dart'
    show InMemoryGoalRepository, InMemoryDailyActionRepository;

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await initializeDateFormatting('ar');
    // WorkloadPanel reads settings from the shared database. Initialize it
    // outside the fake widget clock so SQLite timers cannot leak between tests.
    await GoalDatabase().database;
  });
  for (final locale in ['en', 'ar']) {
    for (final details in [false, true]) {
      testWidgets(
        'expired warning on ${details ? 'details' : 'empty Today'} ($locale)',
        (tester) async {
          tester.view.physicalSize = Size(details ? 400 : 320, 900);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final n = DateTime.now();
          final today = DateTime.utc(n.year, n.month, n.day);
          final goal = Goal(
            id: 'g',
            title: 'Course',
            type: GoalType.quantitative,
            startDate: today.subtract(const Duration(days: 5)),
            deadline: today.subtract(const Duration(days: 1)),
            targetValue: 10,
            currentValue: 1,
            unit: 'lessons',
          );
          final gr = InMemoryGoalRepository()..goals.add(goal);
          final ar = InMemoryDailyActionRepository(gr);
          final gc = GoalCubit(repository: gr);
          final ac = DailyActionCubit(goalRepository: gr, actionRepository: ar);
          await gc.loadGoals();
          addTearDown(gc.close);
          addTearDown(ac.close);
          await tester.pumpWidget(
            MaterialApp(
              locale: Locale(locale),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: appLocalizationsDelegates,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(details ? 1 : 1.3)),
                child: child!,
              ),
              home: MultiBlocProvider(
                providers: [
                  BlocProvider<GoalCubit>.value(value: gc),
                  BlocProvider<DailyActionCubit>.value(value: ac),
                ],
                child: details
                    ? const GoalsDetailsBody(goalId: 'g')
                    : const Scaffold(body: DailyActionsBody()),
              ),
            ),
          );
          await tester.runAsync(() async {
            await Future<void>.delayed(const Duration(milliseconds: 20));
          });
          await tester.pump();
          expect(tester.takeException(), isNull);
          expect(
            find.text(
              locale == 'ar' ? 'الموعد النهائي فات' : 'Deadline passed',
            ),
            findsOneWidget,
          );
          if (details) {
            expect(
              find.textContaining(
                locale == 'ar'
                    ? 'الشغل الكمي الفائت'
                    : 'Missed quantitative work',
              ),
              findsNothing,
            );
          }
        },
      );
    }
  }
  for (final locale in ['en', 'ar']) {
    testWidgets(
      'one scroll reaches last action below three warnings ($locale)',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final n = DateTime.now();
        final today = DateTime.utc(n.year, n.month, n.day);
        Goal g(String id, String title, {int end = 1}) => Goal(
          id: id,
          title: title,
          type: GoalType.quantitative,
          startDate: today.subtract(const Duration(days: 5)),
          deadline: today.add(Duration(days: end)),
          targetValue: 20,
          currentValue: 1,
          unit: 'lessons',
        );
        final gr = InMemoryGoalRepository()
          ..goals.addAll([
            g('expired', 'Expired course', end: -1),
            g('gap', 'Coding course'),
            g('cap', 'Daily limit course'),
            for (var i = 0; i < 8; i++) g('task$i', 'Practice ${i + 1}'),
          ]);
        final ar = InMemoryDailyActionRepository(gr);
        final gc = GoalCubit(repository: gr);
        final ac = DailyActionCubit(goalRepository: gr, actionRepository: ar);
        await gc.loadGoals();
        addTearDown(gc.close);
        addTearDown(ac.close);
        ac.emit(
          ac.state.copyWith(
            status: DailyActionStatusState.loaded,
            actions: [
              for (var i = 0; i < 8; i++)
                DailyAction(
                  id: 'a$i',
                  goalId: 'task$i',
                  actionDate: today,
                  plannedValue: 1,
                  unit: 'lessons',
                ),
            ],
            shortfalls: {
              'cap': PlanShortfall(
                goalId: 'cap',
                unplacedAmount: 2,
                dailyCap: 2,
                suggestedDailyCap: 10,
                suggestedDeadline: today.add(const Duration(days: 9)),
              ),
            },
            infeasibleGoalIds: {'cap', 'gap'},
          ),
        );
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(locale),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
            home: MultiBlocProvider(
              providers: [
                BlocProvider<GoalCubit>.value(value: gc),
                BlocProvider<DailyActionCubit>.value(value: ac),
              ],
              child: const Scaffold(body: DailyActionsBody()),
            ),
          ),
        );
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        });
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.byType(Scrollable), findsOneWidget);
        expect(find.textContaining('Daily limit course'), findsOneWidget);
        final list = find.byType(Scrollable);
        await tester.scrollUntilVisible(
          find.text('Practice 8'),
          220,
          scrollable: list,
        );
        expect(find.text('Practice 8').hitTestable(), findsOneWidget);
        expect(
          find
              .text(locale == 'ar' ? 'المهام اليومية' : 'Daily Actions')
              .first
              .hitTestable(),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.drag(list, const Offset(0, 10000));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Daily limit course').hitTestable(),
          findsOneWidget,
        );
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );
  }
}
