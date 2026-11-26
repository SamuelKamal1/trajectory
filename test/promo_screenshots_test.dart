// Promo screenshot generator: fresh English captures of the key screens
// for the promo video, against a seeded real SQLite (ffi) db, with the
// real app shell (status bar + bottom NavigationBar) and real icon fonts.
//
//   flutter test test/promo_screenshots_test.dart \
//     --dart-define=SCREENSHOTS=true --update-goldens
//
// PNGs land in test/goldens/promo_*.png.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:trajectory/constant.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:trajectory/core/locale/locale_cubit.dart';
import 'package:trajectory/core/theme/app_theme.dart';
import 'package:trajectory/core/theme/theme_cubit.dart';
import 'package:trajectory/l10n/app_localizations.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/views/widgets/daily_actions_body.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_body.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_details_body.dart';
import 'package:trajectory/features/Home/presentation/views/widgets/home_body.dart';
import 'package:trajectory/features/Settings/presentation/views/widgets/settings_list.dart';

const _screenshots = bool.fromEnvironment('SCREENSHOTS');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late File databaseFile;
  late GoalDatabase database;
  late SqliteGoalRepository goalRepository;
  late SqliteDailyActionRepository actionRepository;

  setUpAll(() async {
    final roboto = await File('test/fonts/Roboto.ttf').readAsBytes();
    final arabic = await File('test/fonts/NotoSansArabic.ttf').readAsBytes();
    // The real MaterialIcons font, otherwise every Icon renders as a box.
    final materialIcons = await File(
      '/downloads/toolchain/flutter/bin/cache/artifacts/material_fonts/'
      'MaterialIcons-Regular.otf',
    ).readAsBytes();
    await (FontLoader('Roboto')
          ..addFont(Future.value(ByteData.sublistView(roboto))))
        .load();
    await (FontLoader('NotoSansArabic')
          ..addFont(Future.value(ByteData.sublistView(arabic))))
        .load();
    await (FontLoader('MaterialIcons')
          ..addFont(Future.value(ByteData.sublistView(materialIcons))))
        .load();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    databaseFile = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}'
      'trajectory-promo-${DateTime.now().microsecondsSinceEpoch}.db',
    );
    database = GoalDatabase(databasePath: databaseFile.path);
    goalRepository = SqliteGoalRepository(database: database);
    actionRepository = SqliteDailyActionRepository(database: database);

    final now = DateTime.now().toUtc();
    final today = DateTime.utc(now.year, now.month, now.day);

    final reading = Goal(
      id: 'goal-read',
      title: 'Read 200 pages',
      description: 'Read each day and track progress.',
      type: GoalType.quantitative,
      startDate: today.subtract(const Duration(days: 9)),
      deadline: today.add(const Duration(days: 20)),
      targetValue: 200,
      currentValue: 86,
      unit: 'pages',
    );
    final running = Goal(
      id: 'goal-run',
      title: 'Run 50 km',
      type: GoalType.quantitative,
      startDate: today.subtract(const Duration(days: 4)),
      deadline: today.add(const Duration(days: 25)),
      targetValue: 50,
      currentValue: 12,
      unit: 'km',
    );
    final finished = Goal(
      id: 'goal-done',
      title: 'Finish study plan',
      type: GoalType.quantitative,
      startDate: today.subtract(const Duration(days: 30)),
      deadline: today.subtract(const Duration(days: 2)),
      targetValue: 40,
      currentValue: 40,
      unit: 'sessions',
      status: GoalStatus.completed,
    );
    final habit = Goal(
      id: 'goal-habit',
      title: 'Daily workout',
      type: GoalType.recurring,
      startDate: today,
      endDate: today.add(const Duration(days: 20)),
      frequency: 1,
      period: GoalPeriod.daily,
    );
    for (final g in [reading, running, finished, habit]) {
      await goalRepository.saveGoal(g);
    }

    final planner = GoalPlanningService();
    for (final goal in [reading, running]) {
      final plan = planner.plan(
        GoalPlanningInput(
          goalId: goal.id,
          startDate: goal.startDate,
          endDate: goal.deadline!,
          targetAmount: goal.targetValue!,
          currentAmount: 0,
          unit: goal.unit!,
        ),
      );
      await actionRepository.generateMissing(plan.actions);
    }
    final recent = await actionRepository.getForDateRange(
      today.subtract(const Duration(days: 4)),
      today,
    );
    for (final action in recent.where((a) => a.goalId == 'goal-read')) {
      if (action.actionDate == today.subtract(const Duration(days: 2))) {
        continue;
      }
      if (action.actionDate.isBefore(today)) {
        await actionRepository.complete(action.id);
      }
    }
    await actionRepository.markMissedBefore(today);
  });

  tearDown(() async {
    await database.close();
    if (databaseFile.existsSync()) {
      await databaseFile.delete();
    }
  });

  /// Fake status bar + app body + the app's real bottom NavigationBar
  /// (mirrors ShellScaffold), so captures look like on-device screens.
  Widget buildShell(BuildContext context, Widget body, int tabIndex) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Column(
        children: [
          Container(
            height: 28,
            color: Theme.of(context).scaffoldBackgroundColor,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '9:41',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                Row(
                  children: [
                    Icon(
                      Icons.signal_cellular_alt,
                      size: 15,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    const SizedBox(width: 5),
                    Icon(
                      Icons.wifi,
                      size: 15,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    const SizedBox(width: 5),
                    Icon(
                      Icons.battery_full,
                      size: 16,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(child: body),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tabIndex,
        onDestinationSelected: (_) {},
        backgroundColor: Colors.transparent,
        indicatorColor: primaryColor.withValues(alpha: 0.15),
        destinations: [
          NavigationDestination(
            selectedIcon: Icon(Icons.home_rounded, color: primaryColor),
            icon: Icon(Icons.home_outlined, color: primaryColor),
            label: l10n.navHome,
          ),
          NavigationDestination(
            selectedIcon: Icon(Icons.flag_rounded, color: primaryColor),
            icon: Icon(Icons.flag_outlined, color: primaryColor),
            label: l10n.navGoals,
          ),
          NavigationDestination(
            selectedIcon: Icon(Icons.check_circle, color: primaryColor),
            icon: Icon(Icons.check_circle_outlined, color: primaryColor),
            label: l10n.navDailyActions,
          ),
          NavigationDestination(
            selectedIcon: Icon(Icons.settings_rounded, color: primaryColor),
            icon: Icon(Icons.settings_outlined, color: primaryColor),
            label: l10n.navSettings,
          ),
        ],
      ),
    );
  }

  Future<void> pumpPromo(
    WidgetTester tester,
    Widget Function(BuildContext context, int tabIndex) shellBody,
    String goldenName, {
    Size physicalSize = const Size(780, 1688),
    Future<void> Function(WidgetTester tester)? beforeCapture,
  }) async {
    tester.view.physicalSize = physicalSize;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final goalCubit = GoalCubit(
      repository: goalRepository,
      actionRepository: actionRepository,
    );
    final actionCubit = DailyActionCubit(
      actionRepository: actionRepository,
      goalRepository: goalRepository,
    );
    await tester.runAsync(() async {
      await goalCubit.loadGoals();
      await actionCubit.loadToday();
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<GoalCubit>.value(value: goalCubit),
            BlocProvider<DailyActionCubit>.value(value: actionCubit),
          ],
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            locale: const Locale('en'),
            supportedLocales: LocaleCubit.supported,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: AppTheme.light().copyWith(
              textTheme: AppTheme.light().textTheme.apply(
                fontFamily: 'Roboto',
                fontFamilyFallback: const ['NotoSansArabic'],
              ),
            ),
            home: Builder(builder: (context) => shellBody(context, 0)),
          ),
        ),
      );
      for (var i = 0; i < 12; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump(const Duration(milliseconds: 250));
      }
      if (beforeCapture != null) {
        await beforeCapture(tester);
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 200));
        }
      }
    });
    expect(tester.takeException(), isNull);
    if (_screenshots) {
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/$goldenName.png'),
      );
    }
  }

  testWidgets('promo home en', (tester) async {
    await pumpPromo(
      tester,
      (context, tab) => buildShell(context, const HomeBody(), 0),
      'promo_home_en',
    );
  });

  testWidgets('promo goals en', (tester) async {
    await pumpPromo(
      tester,
      (context, tab) => buildShell(context, const GoalsBody(), 1),
      'promo_goals_en',
    );
  });

  testWidgets('promo goals completed filter en', (tester) async {
    await pumpPromo(
      tester,
      (context, tab) => buildShell(context, const GoalsBody(), 1),
      'promo_goals_completed_en',
      beforeCapture: (tester) async {
        final chip = find.text('Completed');
        if (chip.evaluate().isNotEmpty) {
          await tester.tap(chip.last);
        }
      },
    );
  });

  testWidgets('promo daily actions en', (tester) async {
    await pumpPromo(
      tester,
      (context, tab) => buildShell(context, const DailyActionsBody(), 2),
      'promo_daily_actions_en',
      physicalSize: const Size(780, 2400),
      beforeCapture: (tester) async {
        // The app removes completed rows from the Today list (by design;
        // the tile's isCompleted branch only shows pre-reload). Completing
        // two actions through the repository + reload gives the faithful
        // mixed state: counter reads "2 of N complete", remaining rows
        // stay pending.
        final today = DateTime.now().toUtc();
        final actions = await actionRepository.getForDate(
          DateTime.utc(today.year, today.month, today.day),
        );
        for (final action in actions.take(2)) {
          await actionRepository.complete(action.id);
        }
        final cubit = tester.element(find.byType(DailyActionsBody))
            .read<DailyActionCubit>();
        await cubit.loadToday();
      },
    );
  });

  testWidgets('promo goal details en', (tester) async {
    await pumpPromo(
      tester,
      (context, tab) => buildShell(
        context,
        const GoalsDetailsBody(goalId: 'goal-read'),
        1,
      ),
      'promo_goal_details_en',
      physicalSize: const Size(780, 2600),
    );
  });

  testWidgets('promo settings en', (tester) async {
    await pumpPromo(
      tester,
      (context, tab) => buildShell(
        context,
        MultiBlocProvider(
          providers: [
            BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
            BlocProvider<LocaleCubit>(create: (_) => LocaleCubit()),
          ],
          child: const SingleChildScrollView(child: SettingsList()),
        ),
        3,
      ),
      'promo_settings_en',
      physicalSize: const Size(780, 2600),
    );
  });
}
