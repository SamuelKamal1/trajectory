import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/core/locale/localization_delegates.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_state.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_body.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/l10n/app_localizations.dart';
import 'daily_actions_widget_test.dart'
    show InMemoryGoalRepository, InMemoryDailyActionRepository;

void main() {
  for (final lang in ['en', 'ar']) {
    testWidgets(
      'retains data through error, filter, refresh and dismiss ($lang)',
      (tester) async {
        tester.view.physicalSize = const Size(320, 700);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final gr = InMemoryGoalRepository();
        final ar = InMemoryDailyActionRepository(gr);
        final gc = GoalCubit(repository: gr, actionRepository: ar);
        final ac = DailyActionCubit(goalRepository: gr, actionRepository: ar);
        addTearDown(gc.close);
        addTearDown(ac.close);
        final n = DateTime.now();
        final today = DateTime.utc(n.year, n.month, n.day);
        gr.goals.add(
          Goal(
            id: 'g',
            title: 'Course',
            type: GoalType.quantitative,
            startDate: today,
            deadline: today.add(const Duration(days: 10)),
            targetValue: 10,
            unit: 'lessons',
          ),
        );
        await gc.loadGoals();
        gc.emit(
          gc.state.copyWith(
            status: GoalStatusState.failure,
            errorMessage: 'Sensitive database implementation detail',
          ),
        );
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(lang),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
            home: MultiBlocProvider(
              providers: [
                BlocProvider.value(value: gc),
                BlocProvider.value(value: ac),
              ],
              child: const Scaffold(body: GoalsBody()),
            ),
          ),
        );
        await tester.pump();
        expect(find.byKey(const ValueKey('goal-card-g')), findsOneWidget);
        expect(find.textContaining('Sensitive database'), findsNothing);
        expect(
          find.text(
            lang == 'ar'
                ? 'العملية ماكملتش. جرّب تاني.'
                : "Couldn't complete that. Try again.",
          ),
          findsOneWidget,
        );
        gc.selectFilter(1);
        await tester.pump();
        expect(find.byKey(const ValueKey('goal-card-g')), findsOneWidget);
        await tester.tap(find.byTooltip(lang == 'ar' ? 'إخفاء' : 'Dismiss'));
        await tester.pump();
        expect(gc.state.errorMessage, isNull);
        expect(find.byKey(const ValueKey('goal-card-g')), findsOneWidget);
        gc.emit(gc.state.copyWith(status: GoalStatusState.loading));
        await tester.pump();
        expect(find.byKey(const ValueKey('goal-card-g')), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        gc.emit(
          gc.state.copyWith(
            status: GoalStatusState.failure,
            errorMessage: 'planInfeasible:quantitative',
          ),
        );
        await tester.pump();
        expect(
          find.byTooltip(lang == 'ar' ? 'إعادة المحاولة' : 'Retry'),
          findsNothing,
        );
        await gc.loadGoals();
        await tester.pumpAndSettle();
        expect(gc.state.status, GoalStatusState.loaded);
        expect(gc.state.errorMessage, isNull);
        expect(gr.goals.single.dailyCap, isNull);
        expect(find.byKey(const ValueKey('goal-card-g')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('empty load failure can retry without restarting ($lang)', (
      tester,
    ) async {
      final gr = InMemoryGoalRepository();
      final ar = InMemoryDailyActionRepository(gr);
      final gc = GoalCubit(repository: gr, actionRepository: ar);
      final ac = DailyActionCubit(goalRepository: gr, actionRepository: ar);
      addTearDown(gc.close);
      addTearDown(ac.close);
      gc.emit(
        gc.state.copyWith(
          status: GoalStatusState.failure,
          errorMessage: 'Database failed',
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(lang),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          home: MultiBlocProvider(
            providers: [
              BlocProvider.value(value: gc),
              BlocProvider.value(value: ac),
            ],
            child: const Scaffold(body: GoalsBody()),
          ),
        ),
      );
      await tester.pump();
      expect(
        find.byTooltip(lang == 'ar' ? 'إعادة المحاولة' : 'Retry'),
        findsOneWidget,
      );
      await tester.tap(
        find.byTooltip(lang == 'ar' ? 'إعادة المحاولة' : 'Retry'),
      );
      await tester.pumpAndSettle();
      expect(gc.state.status, GoalStatusState.loaded);
      expect(gc.state.errorMessage, isNull);
      expect(tester.takeException(), isNull);
    });
  }
}
