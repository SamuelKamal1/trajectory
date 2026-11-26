import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trajectory/core/theme/theme_cubit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/core/theme/app_theme.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_form_cubit.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/active_goals.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/active_goals_tile.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_banner.dart';

void main() {
  test(
    'saved goals and theme survive fresh database and theme controllers',
    () async {
      SharedPreferences.setMockInitialValues({});
      final path =
          '${Directory.systemTemp.path}/trajectory-restart-${DateTime.now().microsecondsSinceEpoch}.db';
      var db = GoalDatabase(databasePath: path);
      final goal = Goal(
        id: 'existing',
        title: 'Existing goal',
        type: GoalType.quantitative,
        startDate: DateTime.now(),
        targetValue: 10,
        currentValue: 2,
        unit: 'pages',
      );
      await SqliteGoalRepository(database: db).saveGoal(goal);
      final theme = ThemeCubit();
      await theme.setMode(ThemeMode.dark);
      await theme.close();
      await db.close();
      db = GoalDatabase(databasePath: path);
      final reloaded = await SqliteGoalRepository(database: db).getGoals();
      final restoredTheme = ThemeCubit();
      await restoredTheme.load();
      expect(restoredTheme.state, ThemeMode.dark);
      expect(reloaded.single.toMap(), goal.toMap());
      expect(
        reloaded.single.toMap().keys.where(
          (key) => key.contains('color') || key.contains('theme'),
        ),
        isEmpty,
      );
      await restoredTheme.setMode(ThemeMode.light);
      await restoredTheme.close();
      final lightTheme = ThemeCubit();
      await lightTheme.load();
      expect(lightTheme.state, ThemeMode.light);
      await lightTheme.close();
      await db.close();
      File(path).deleteSync();
    },
  );
  testWidgets(
    'saved quantitative and recurring cards follow live theme and reload',
    (tester) async {
      final path =
          '${Directory.systemTemp.path}/trajectory-theme-${DateTime.now().microsecondsSinceEpoch}.db';
      final db = GoalDatabase(databasePath: path);
      final repo = SqliteGoalRepository(database: db);
      final actions = SqliteDailyActionRepository(database: db);
      final cubit = GoalCubit(repository: repo, actionRepository: actions);
      final mode = ValueNotifier(ThemeMode.dark);
      addTearDown(() async {
        mode.dispose();
        await cubit.close();
        await db.close();
        if (File(path).existsSync()) File(path).deleteSync();
      });
      Future<void> render(List<Goal> goals) async {
        await tester.pumpWidget(
          ValueListenableBuilder<ThemeMode>(
            valueListenable: mode,
            builder: (context, value, child) => MaterialApp(
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: value,
              home: Scaffold(
                body: Column(
                  children: [
                    GoalsBanner(goals: goals),
                    ActiveGoals(goals: goals),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      void verify(ThemeMode value) {
        final scheme = value == ThemeMode.dark
            ? AppTheme.dark().colorScheme
            : AppTheme.light().colorScheme;
        for (final tile in find.byType(ActiveGoalsTile).evaluate()) {
          final containers = find
              .ancestor(
                of: find.byWidget(tile.widget),
                matching: find.byType(Container),
              )
              .evaluate();
          final card = containers
              .map((e) => e.widget as Container)
              .firstWhere(
                (w) =>
                    w.decoration is BoxDecoration &&
                    (w.decoration as BoxDecoration).border != null,
              );
          expect((card.decoration as BoxDecoration).color, scheme.surface);
        }
        final summary = tester.widget<Text>(
          find.textContaining('average progress'),
        );
        final background = Color.alphaBlend(
          AppTheme.seed.withValues(alpha: .1),
          value == ThemeMode.dark
              ? AppTheme.dark().scaffoldBackgroundColor
              : AppTheme.light().scaffoldBackgroundColor,
        );
        final text = summary.style!.color!;
        final visibleText = Color.alphaBlend(text, background);
        final a = visibleText.computeLuminance(),
            b = background.computeLuminance();
        expect(
          ((a > b ? a : b) + .05) / ((a > b ? b : a) + .05),
          greaterThanOrEqualTo(4.5),
        );
      }

      for (final creationMode in [ThemeMode.dark, ThemeMode.light]) {
        mode.value = creationMode;
        await render(await tester.runAsync(repo.getGoals) ?? []);
        await tester.runAsync(() async {
          final form = GoalFormCubit();
          form.titleController.text = 'Quantity ${creationMode.name}';
          form.targetValueController.text = '10';
          form.unitController.text = 'pages';
          form.setStartDate(DateTime.now());
          form.setDeadline(DateTime.now().add(const Duration(days: 4)));
          await cubit.addGoal(form.createGoal());
          await form.close();
          final recurring = GoalFormCubit(initialType: GoalType.recurring);
          recurring.titleController.text = 'Recurring ${creationMode.name}';
          recurring.frequencyController.text = '1';
          recurring.setPeriod(GoalPeriod.daily);
          recurring.setStartDate(DateTime.now());
          recurring.setEndDate(DateTime.now().add(const Duration(days: 4)));
          await cubit.addGoal(recurring.createGoal());
          await recurring.close();
        });
        await render(cubit.state.goals);
        verify(creationMode);
        final other = creationMode == ThemeMode.dark
            ? ThemeMode.light
            : ThemeMode.dark;
        mode.value = other;
        await tester.pumpAndSettle();
        verify(other);
        mode.value = creationMode;
        await tester.pumpAndSettle();
        verify(creationMode);
        await tester.runAsync(cubit.loadGoals);
        await render(cubit.state.goals);
        verify(creationMode);
        expect(tester.takeException(), isNull);
      }
    },
  );
}
