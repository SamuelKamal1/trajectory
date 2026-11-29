import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:trajectory/core/widgets/app_snakbars.dart';
import 'package:trajectory/features/DailyActions/presentation/views/widgets/skip_action_flow.dart';
// Screenshot generator + smoke test for the main screens.
//
// Renders each screen against a seeded real SQLite (ffi) database at phone
// size. In CI this only verifies the screens render without exceptions.
// To regenerate the golden images used in the README:
//
//   flutter test test/screenshot_test.dart \
//     --dart-define=SCREENSHOTS=true --update-goldens
//
// then copy test/goldens/*.png into screenshots/.
import 'dart:io';
import 'package:trajectory/core/notifications/reminder_permission_setup.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_date_field.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/add_goal_text_field.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/edit_goal_bottom_sheet.dart';
import 'package:trajectory/features/Settings/presentation/views/widgets/release_help.dart';
import 'package:trajectory/features/Settings/presentation/views/widgets/backup_settings_section.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/add_goal_bottom_sheet.dart';
import 'package:trajectory/core/widgets/app_button.dart';
import 'package:trajectory/features/DailyActions/presentation/views/widgets/workload_panel.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/plan_recovery_dialog.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/planning_options.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_form_cubit.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/core/locale/locale_cubit.dart';
import 'package:trajectory/core/theme/app_theme.dart';
import 'package:trajectory/core/theme/theme_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/views/widgets/daily_actions_body.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_body.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_activity_chart.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_details_body.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_dialogs.dart';
import 'package:trajectory/features/Home/presentation/views/widgets/home_body.dart';
import 'package:trajectory/features/Settings/presentation/views/widgets/settings_list.dart';
import 'package:trajectory/core/locale/localization_delegates.dart';

const _screenshots = bool.fromEnvironment('SCREENSHOTS');

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // Load real fonts in every mode: the blocky Ahem fallback is far wider
    // than any real font, so without this the 320px/3x smoke run reports
    // overflows no real device would hit. Golden comparison still only
    // happens in SCREENSHOTS mode.
    {
      final bytes = await File('test/fonts/Roboto.ttf').readAsBytes();
      // Noto Sans Arabic is registered under the same family so Arabic
      // glyphs fall back to it wherever Roboto lacks coverage.
      final arabicBytes = await File(
        'test/fonts/NotoSansArabic.ttf',
      ).readAsBytes();
      final loader = FontLoader('Roboto')
        ..addFont(Future.value(ByteData.sublistView(bytes)));
      await loader.load();
      await (FontLoader(
        'NotoSansArabic',
      )..addFont(Future.value(ByteData.sublistView(arabicBytes)))).load();
      // Button labels styled via styleFrom(textStyle:) lose the theme
      // font family in the test environment (they fall back to Ahem),
      // so register Roboto under that name too. Device rendering is
      // unaffected; this only keeps golden captures legible.
      await (FontLoader(
        'Ahem',
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
      final flutterRoot =
          Platform.environment['FLUTTER_ROOT'] ?? '/tmp/flutter';
      final iconBytes = await File(
        '$flutterRoot/bin/cache/artifacts/material_fonts/'
        'MaterialIcons-Regular.otf',
      ).readAsBytes();
      final iconLoader = FontLoader('MaterialIcons')
        ..addFont(Future.value(ByteData.sublistView(iconBytes)));
      await iconLoader.load();
    }
    binding;
  });

  late File databaseFile;
  late GoalDatabase database;
  late SqliteGoalRepository goalRepository;
  late SqliteDailyActionRepository actionRepository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    databaseFile = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}'
      'trajectory-shot-${DateTime.now().microsecondsSinceEpoch}.db',
    );
    database = GoalDatabase(databasePath: databaseFile.path);
    goalRepository = SqliteGoalRepository(database: database);
    actionRepository = SqliteDailyActionRepository(database: database);

    final now = DateTime.now().toUtc();
    final today = DateTime.utc(now.year, now.month, now.day);
    final reading = Goal(
      id: 'goal-reading',
      title: 'Read 300 pages',
      description: 'Read each day and track progress.',
      type: GoalType.quantitative,
      startDate: today.subtract(const Duration(days: 9)),
      deadline: today.add(const Duration(days: 20)),
      targetValue: 300,
      currentValue: 90,
      unit: 'pages',
      splitUnits: true,
    );
    final running = Goal(
      id: 'goal-running',
      title: 'Run 50 km',
      type: GoalType.quantitative,
      startDate: today.subtract(const Duration(days: 4)),
      deadline: today.add(const Duration(days: 25)),
      targetValue: 50,
      currentValue: 8,
      unit: 'km',
    );
    await goalRepository.saveGoal(reading);
    await goalRepository.saveGoal(running);

    await goalRepository.saveGoal(
      Goal(
        id: 'goal-habit',
        title: 'Stretching habit',
        type: GoalType.recurring,
        startDate: today,
        endDate: today.add(const Duration(days: 20)),
        frequency: 1,
        period: GoalPeriod.daily,
      ),
    );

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
    // Complete the last few days for the reading goal and leave one missed.
    final recent = await actionRepository.getForDateRange(
      today.subtract(const Duration(days: 4)),
      today,
    );
    for (final action in recent.where((a) => a.goalId == 'goal-reading')) {
      if (action.actionDate == today.subtract(const Duration(days: 2))) {
        continue; // becomes "missed" below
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

  Future<void> pumpScreen(
    WidgetTester tester,
    Widget body,
    String goldenName, {
    bool dark = false,
    Locale? locale,
    Size physicalSize = const Size(1170, 2532),
    double devicePixelRatio = 3,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = physicalSize;
    tester.view.devicePixelRatio = devicePixelRatio;
    addTearDown(tester.view.reset);
    final goalCubit = GoalCubit(
      repository: goalRepository,
      actionRepository: actionRepository,
    );
    final actionCubit = DailyActionCubit(
      actionRepository: actionRepository,
      goalRepository: goalRepository,
    );
    // Real-async zone: sqflite ffi futures cannot complete in the fake-async
    // zone that testWidgets bodies run in.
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
            locale: locale,
            supportedLocales: LocaleCubit.supported,
            localizationsDelegates: appLocalizationsDelegates,
            theme: dark
                ? AppTheme.dark().copyWith(
                    textTheme: AppTheme.dark().textTheme.apply(
                      fontFamily: locale?.languageCode == 'ar'
                          ? 'NotoSansArabic'
                          : 'Roboto',
                      fontFamilyFallback: const ['Roboto'],
                    ),
                  )
                : locale != null
                ? AppTheme.light().copyWith(
                    textTheme: AppTheme.light().textTheme.apply(
                      fontFamily: 'NotoSansArabic',
                      fontFamilyFallback: const ['Roboto'],
                    ),
                  )
                : AppTheme.light().copyWith(
                    textTheme: AppTheme.light().textTheme.apply(
                      fontFamily: 'Roboto',
                    ),
                  ),
            home: Scaffold(
              body: MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
                child: body,
              ),
            ),
          ),
        ),
      );
      // Bounded pumping: some progress animations never fully settle.
      for (var i = 0; i < 12; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump(const Duration(milliseconds: 250));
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

  for (final lang in ['ar', 'en']) {
    for (final dark in [false, true]) {
      testWidgets(
        'ui114 standard snackbar and notification switch $lang $dark',
        (tester) async {
          final tag = '${lang}_${dark ? 'dark' : 'light'}';
          await pumpScreen(
            tester,
            MultiBlocProvider(
              providers: [
                BlocProvider(create: (_) => ThemeCubit()),
                BlocProvider(create: (_) => LocaleCubit()),
              ],
              child: const SettingsList(),
            ),
            'ui114_notification_switch_$tag',
            dark: dark,
            locale: Locale(lang),
            physicalSize: const Size(390, 1800),
            devicePixelRatio: 1,
          );
          final notification = tester.widget<Switch>(find.byType(Switch).first);
          final c = tester.element(find.byType(SettingsList));
          AppSnakbars.showSuccess(c, message: c.l10n.skipSaved);
          await tester.pumpAndSettle();
          if (_screenshots) {
            await expectLater(
              find.byType(MaterialApp),
              matchesGoldenFile('goldens/ui114_standard_snackbar_$tag.png'),
            );
          }
          await pumpScreen(
            tester,
            const ReminderHelpView(),
            'ui114_popup_switch_$tag',
            dark: dark,
            locale: Locale(lang),
            physicalSize: const Size(390, 1800),
            devicePixelRatio: 1,
          );
          await tester.tap(find.byType(SwitchListTile));
          await tester.pumpAndSettle();
          if (_screenshots) {
            await expectLater(
              find.byType(MaterialApp),
              matchesGoldenFile('goldens/ui114_popup_switch_on_$tag.png'),
            );
          }
          final popup = tester.widget<SwitchListTile>(
            find.byType(SwitchListTile),
          );
          expect(popup.activeThumbColor, notification.activeThumbColor);
          expect(popup.activeTrackColor, notification.activeTrackColor);
          expect(popup.inactiveThumbColor, notification.inactiveThumbColor);
          expect(
            popup.trackOutlineColor?.resolve({}),
            notification.trackOutlineColor?.resolve({}),
          );
        },
      );
    }
  }

  for (final lang in ['ar', 'en']) {
    for (final dark in [false, true]) {
      testWidgets('ui112 skip confirmation and persistent undo $lang $dark', (
        tester,
      ) async {
        final localNow = DateTime.now();
        final day = DateTime.utc(localNow.year, localNow.month, localNow.day);
        await tester.runAsync(
          () => goalRepository.saveGoal(
            Goal(
              id: 'skip-demo',
              title: lang == 'ar' ? 'قراءة ١٠ صفحات' : 'Read 10 pages',
              type: GoalType.quantitative,
              startDate: day,
              deadline: day,
              targetValue: 10,
              unit: 'pages',
              splitUnits: true,
            ),
          ),
        );
        final tag = '${lang}_${dark ? 'dark' : 'light'}';
        await pumpScreen(
          tester,
          const DailyActionsBody(),
          'ui112_skip_before_$tag',
          dark: dark,
          locale: Locale(lang),
          physicalSize: const Size(390, 1100),
          devicePixelRatio: 1,
        );
        final c = tester.element(find.byType(DailyActionsBody));
        final ac = c.read<DailyActionCubit>();
        final a = ac.state.actions.firstWhere(
          (a) =>
              a.goalId == 'skip-demo' && a.status == DailyActionStatus.planned,
        );
        await tester.runAsync(() async {
          changeActionSkip(c, a);
          await Future<void>.delayed(const Duration(milliseconds: 100));
        });
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        if (_screenshots) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/ui112_extend_$tag.png'),
          );
        }
        final confirm = c.l10n.skipExtendConfirm;
        await tester.runAsync(() async {
          await tester.tap(find.text(confirm));
          await Future<void>.delayed(const Duration(milliseconds: 100));
        });
        await tester.pumpAndSettle();
        expect(
          (await tester.runAsync(() => actionRepository.getById(a.id)))!.status,
          DailyActionStatus.skipped,
        );
        final snack = tester.widget<SnackBar>(find.byType(SnackBar));
        expect(snack.behavior, SnackBarBehavior.floating);
        expect(snack.duration, const Duration(seconds: 7));
        expect(snack.shape, isA<RoundedRectangleBorder>());
        expect((snack.content as Text).style?.color, Colors.white);
        if (_screenshots) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/ui114_skip_snackbar_$tag.png'),
          );
        }
        await tester.tap(find.widgetWithText(SnackBarAction, c.l10n.undoSkip));
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 100));
        });
        await tester.pumpAndSettle();
        expect(
          (await tester.runAsync(() => actionRepository.getById(a.id)))!.status,
          DailyActionStatus.planned,
        );
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();
        if (_screenshots) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/ui114_undo_snackbar_$tag.png'),
          );
        }
        await tester.pump(const Duration(seconds: 8));
        await tester.pumpAndSettle();
        await tester.runAsync(() => changeActionSkip(c, a));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 8));
        await tester.pumpAndSettle();
        expect(find.byType(SnackBar), findsNothing);
        await tester.ensureVisible(
          find.widgetWithText(ExpansionTile, c.l10n.skippedActions),
        );
        await tester.tap(
          find.widgetWithText(ExpansionTile, c.l10n.skippedActions),
        );
        await tester.pumpAndSettle();
        expect(find.text(c.l10n.undoSkip), findsWidgets);
        if (_screenshots) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/ui112_undo_$tag.png'),
          );
        }
      });
      testWidgets('ui112 overlay settings $lang $dark', (tester) async {
        await pumpScreen(
          tester,
          const ReminderHelpView(),
          'ui112_help_top_${lang}_$dark',
          dark: dark,
          locale: Locale(lang),
          physicalSize: const Size(390, 1800),
          devicePixelRatio: 1,
        );
        if (_screenshots) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(
              'goldens/ui112_overlay_settings_${lang}_${dark ? 'dark' : 'light'}.png',
            ),
          );
        }
      });
    }
  }

  testWidgets(
    'Cairo midnight real add sheet calendar dates persist unchanged',
    (tester) async {
      final now = DateTime.now();
      final today = DateTime.utc(now.year, now.month, now.day);
      Goal? result;
      await pumpScreen(
        tester,
        Builder(
          builder: (c) => TextButton(
            onPressed: () async {
              result = await addGoalBottomSheet(c);
            },
            child: const Text('open midnight add'),
          ),
        ),
        'ui110_midnight_base',
        locale: const Locale('en'),
        physicalSize: const Size(390, 1800),
        devicePixelRatio: 1,
      );
      await tester.tap(find.text('open midnight add'));
      await tester.pumpAndSettle();
      final fields = tester
          .widgetList<AddGoalTextField>(find.byType(AddGoalTextField))
          .toList();
      fields[0].controller!.text = 'Midnight Cairo';
      fields[3].controller!.text = '4';
      fields[4].controller!.text = 'pages';
      final splitBox = find.byKey(const ValueKey('splitUnitsCheckbox'));
      await tester.ensureVisible(splitBox);
      await tester.tap(splitBox);
      await tester.pumpAndSettle();
      for (var i = 0; i < 2; i++) {
        final field = find.descendant(
          of: find.byType(GoalDateField).at(i),
          matching: find.byType(TextFormField),
        );
        await tester.ensureVisible(field);
        await tester.tap(field);
        await tester.pumpAndSettle();
        final picker = tester.widget<DatePickerDialog>(
          find.byType(DatePickerDialog),
        );
        expect(
          picker.initialDate,
          DateTime(today.year, today.month, today.day),
        );
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.byType(AppButton).first);
      if (_screenshots) {
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/ui110_midnight_add.png'),
        );
      }
      await tester.tap(find.byType(AppButton).first);
      await tester.pumpAndSettle();
      expect(result, isNotNull);
      expect(result!.startDate, today);
      expect(result!.deadline, today);
      expect(result!.splitUnits, true);
      final gc = GoalCubit(
        repository: goalRepository,
        actionRepository: actionRepository,
      );
      await tester.runAsync(() async {
        await gc.addGoal(result!);
        expect(gc.state.errorMessage, isNull);
        final saved = (await goalRepository.getGoals()).singleWhere(
          (g) => g.id == result!.id,
        );
        expect(saved.startDate, today);
        expect(saved.deadline, today);
        final actions = await actionRepository.getForDateRange(today, today);
        expect(actions.where((a) => a.goalId == result!.id).length, 4);
        await gc.close();
      });
      // Simulated date-picker output at00:30 Cairo uses calendar components,
      // never the instant-to-UTC conversion used by the old test fixtures.
      final model = GoalFormCubit();
      model.setStartDate(DateTime(2026, 11, 24, 0, 30));
      model.setDeadline(DateTime(2026, 11, 24, 0, 30));
      expect(model.startDate, DateTime.utc(2026, 11, 24));
      expect(model.deadline, DateTime.utc(2026, 11, 24));
      await model.close();
    },
  );

  for (final ar in [true, false]) {
    for (final dark in [false, true]) {
      final tag = '${ar ? 'ar' : 'en'}_${dark ? 'dark' : 'light'}';
      testWidgets('ui109 actual incompatible edit form $tag', (tester) async {
        final now = DateTime.now();
        final goal = Goal(
          id: 'conflict',
          title: ar ? 'قراءة' : 'Reading',
          type: GoalType.quantitative,
          startDate: DateTime.utc(now.year, now.month, now.day),
          deadline: DateTime.utc(now.year, now.month, now.day),
          targetValue: 10,
          unit: 'pages',
          splitUnits: true,
          dailyCap: 2,
        );
        await pumpScreen(
          tester,
          Builder(
            builder: (c) => TextButton(
              onPressed: () => editGoalBottomSheet(c, goal),
              child: const Text('edit actual'),
            ),
          ),
          'ui109_actual_conflict_base_$tag',
          locale: Locale(ar ? 'ar' : 'en'),
          dark: dark,
          physicalSize: const Size(320, 1100),
          devicePixelRatio: 1,
        );
        await tester.tap(find.text('edit actual'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byType(AppButton).first);
        await tester.tap(find.byType(AppButton).first);
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(tester.takeException(), isNull);
        if (_screenshots) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/ui109_actual_conflict_$tag.png'),
          );
        }
        await tester.tap(
          find.text(
            ar ? 'كمّل تعديل الأيام أو الحدود' : 'Keep editing days or limits',
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byType(AppButton).last);
        await tester.pumpAndSettle();
      });
      testWidgets('ui109 incompatible recovery $tag', (tester) async {
        final now = DateTime.now();
        final model = GoalFormCubit(
          initialGoal: Goal(
            id: 'conflict',
            title: ar ? 'قراءة' : 'Reading',
            type: GoalType.quantitative,
            startDate: DateTime.utc(now.year, now.month, now.day),
            deadline: DateTime.utc(now.year, now.month, now.day),
            targetValue: 10,
            unit: 'pages',
            splitUnits: true,
            dailyCap: 2,
          ),
        );
        await pumpScreen(
          tester,
          Builder(
            builder: (c) => TextButton(
              onPressed: () => showPlanRecovery(c, model),
              child: const Text('conflict'),
            ),
          ),
          'ui109_conflict_base_$tag',
          locale: Locale(ar ? 'ar' : 'en'),
          dark: dark,
          physicalSize: const Size(320, 1100),
          devicePixelRatio: 1,
        );
        await tester.tap(find.text('conflict'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (_screenshots) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/ui109_conflict_$tag.png'),
          );
        }
        expect(model.targetValueController.text, '10');
        await tester.tap(
          find.text(
            ar ? 'كمّل تعديل الأيام أو الحدود' : 'Keep editing days or limits',
          ),
        );
        await tester.pumpAndSettle();
        await model.close();
      });
      for (final help in [true, false]) {
        testWidgets('ui109 ${help ? 'reminder' : 'privacy'} $tag', (
          tester,
        ) async {
          await pumpScreen(
            tester,
            help ? const ReminderHelpView() : const PrivacyPolicyView(),
            'ui109_${help ? 'reminder' : 'privacy'}_$tag',
            locale: Locale(ar ? 'ar' : 'en'),
            dark: dark,
            physicalSize: Size(320, help ? 2500 : 4200),
            devicePixelRatio: 1,
          );
        });
      }
      testWidgets('ui109 restore confirmation $tag', (tester) async {
        await pumpScreen(
          tester,
          const BackupSettingsSection(),
          'ui109_backup_$tag',
          locale: Locale(ar ? 'ar' : 'en'),
          dark: dark,
          physicalSize: const Size(320, 1100),
          devicePixelRatio: 1,
        );
        await tester.tap(
          find.text(ar ? 'استيراد نسخة من النص' : 'Import backup text'),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (_screenshots) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/ui109_restore_merge_$tag.png'),
          );
        }
        await tester.tap(find.byType(CheckboxListTile));
        await tester.pumpAndSettle();
        await tester.tap(find.text(ar ? 'متابعة' : 'Continue'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (_screenshots) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/ui109_restore_replace_$tag.png'),
          );
        }
      });
      for (final expanded in [false, true]) {
        testWidgets('ui109 actual add sheet $tag $expanded', (tester) async {
          final oldShadows = debugDisableShadows;
          debugDisableShadows = false;
          await pumpScreen(
            tester,
            Builder(
              builder: (c) => TextButton(
                onPressed: () => addGoalBottomSheet(c),
                child: const Text('open'),
              ),
            ),
            'ui109_open_${tag}_$expanded',
            locale: Locale(ar ? 'ar' : 'en'),
            dark: dark,
            physicalSize: const Size(320, 2600),
            devicePixelRatio: 1,
          );
          await tester.tap(find.text('open'));
          await tester.pumpAndSettle();
          if (expanded) {
            await tester.ensureVisible(find.byType(ExpansionTile));
            await tester.tap(find.byType(ExpansionTile));
            await tester.pumpAndSettle();
          }
          await tester.ensureVisible(find.byType(AppButton).last);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          if (_screenshots) {
            await expectLater(
              find.byType(MaterialApp),
              matchesGoldenFile(
                'goldens/ui109_actual_sheet_${tag}_${expanded ? 'expanded' : 'collapsed'}.png',
              ),
            );
          }
          debugDisableShadows = oldShadows;
        });
      }
    }
  }
  testWidgets('home screen', (tester) async {
    await pumpScreen(tester, const HomeBody(), 'home');
  });

  for (final width in [320.0, 390.0]) {
    testWidgets('Arabic Home full month at $width', (tester) async {
      await pumpScreen(
        tester,
        const HomeBody(),
        'home_ar_${width.toInt()}',
        locale: const Locale('ar'),
        physicalSize: Size(width, 844),
        devicePixelRatio: 1,
      );
    });
  }

  testWidgets('goals screen', (tester) async {
    await pumpScreen(tester, const GoalsBody(), 'goals');
  });

  testWidgets('goals dark theme quantity and recurring', (tester) async {
    await pumpScreen(
      tester,
      const GoalsBody(),
      'goals_theme_dark',
      dark: true,
      physicalSize: const Size(390, 844),
      devicePixelRatio: 1,
    );
  });
  testWidgets('goals light theme quantity and recurring', (tester) async {
    await pumpScreen(
      tester,
      const GoalsBody(),
      'goals_theme_light',
      physicalSize: const Size(390, 844),
      devicePixelRatio: 1,
    );
  });

  testWidgets('goal details dark complete page', (tester) async {
    await pumpScreen(
      tester,
      const GoalsDetailsBody(goalId: 'goal-reading'),
      'details_theme_dark',
      dark: true,
      physicalSize: const Size(390, 1900),
      devicePixelRatio: 1,
    );
  });
  testWidgets('goal details light complete page', (tester) async {
    await pumpScreen(
      tester,
      const GoalsDetailsBody(goalId: 'goal-reading'),
      'details_theme_light',
      physicalSize: const Size(390, 1900),
      devicePixelRatio: 1,
    );
  });

  for (final dark in [false, true]) {
    testWidgets('goal details live theme round trip $dark', (tester) async {
      await pumpScreen(
        tester,
        const GoalsDetailsBody(goalId: 'goal-reading'),
        'details_switch_${dark ? 'dark' : 'light'}',
        dark: dark,
        physicalSize: const Size(390, 1900),
        devicePixelRatio: 1,
      );
      final original = tester.widget<MaterialApp>(find.byType(MaterialApp));
      final detailContext = tester.element(find.byType(GoalsDetailsBody));
      final savedGoalCubit = detailContext.read<GoalCubit>();
      final savedActionCubit = detailContext.read<DailyActionCubit>();
      void verify(bool isDark) {
        final scheme = isDark
            ? AppTheme.dark().colorScheme
            : AppTheme.light().colorScheme;
        for (final label in [
          'Start Date',
          'Deadline',
          'Target',
          'Read each day and track progress.',
        ]) {
          for (final text in tester.widgetList<Text>(find.text(label))) {
            expect(text.style!.color, scheme.onSurface);
          }
        }
      }

      verify(dark);
      for (final mode in [!dark, dark]) {
        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<GoalCubit>.value(value: savedGoalCubit),
              BlocProvider<DailyActionCubit>.value(value: savedActionCubit),
            ],
            child: MaterialApp(
              theme: mode ? AppTheme.dark() : AppTheme.light(),
              supportedLocales: original.supportedLocales,
              localizationsDelegates: original.localizationsDelegates,
              home: original.home,
            ),
          ),
        );
        await tester.runAsync(() async {
          for (var i = 0; i < 6; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 10));
            await tester.pump(const Duration(milliseconds: 250));
          }
        });
        verify(mode);
      }
      expect(tester.takeException(), isNull);
    });
    for (final progress in [false, true]) {
      testWidgets('details dialog ${progress ? 'progress' : 'delete'} $dark', (
        tester,
      ) async {
        await pumpScreen(
          tester,
          Builder(
            builder: (context) => TextButton(
              onPressed: () {
                final goal = context.read<GoalCubit>().state.goals.firstWhere(
                  (g) => g.id == 'goal-reading',
                );
                if (progress) {
                  showUpdateProgressDialog(context, goal);
                } else {
                  showDeleteGoalDialog(context, goal);
                }
              },
              child: const Text('Open dialog'),
            ),
          ),
          'dialog_base',
          dark: dark,
        );
        await tester.tap(find.text('Open dialog'));
        await tester.pumpAndSettle();
        final cancel = tester.widget<Text>(find.text('Cancel'));
        expect(
          cancel.style!.color,
          (dark ? AppTheme.dark() : AppTheme.light()).colorScheme.onSurface,
        );
        expect(tester.takeException(), isNull);
        if (_screenshots) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(
              'goldens/dialog_${progress ? 'progress' : 'delete'}_${dark ? 'dark' : 'light'}.png',
            ),
          );
        }
      });
    }
  }

  for (final ar in [true, false]) {
    for (final dark in [false, true]) {
      final tag = '${ar ? 'ar' : 'en'}_${dark ? 'dark' : 'light'}';
      testWidgets('ui108 reminder $tag', (tester) async {
        await pumpScreen(
          tester,
          MultiBlocProvider(
            providers: [
              BlocProvider(create: (_) => ThemeCubit()),
              BlocProvider(create: (_) => LocaleCubit()),
            ],
            child: const SingleChildScrollView(child: SettingsList()),
          ),
          'ui108_settings_$tag',
          locale: Locale(ar ? 'ar' : 'en'),
          dark: dark,
          physicalSize: const Size(320, 1100),
          devicePixelRatio: 1,
        );
        await tester.tap(find.byKey(const ValueKey('reminder-window')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (_screenshots) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/ui108_reminder_$tag.png'),
          );
        }
      });
      testWidgets('ui108 workload $tag', (tester) async {
        await pumpScreen(
          tester,
          const SingleChildScrollView(child: WorkloadPanel()),
          'ui108_workload_base_$tag',
          locale: Locale(ar ? 'ar' : 'en'),
          dark: dark,
          physicalSize: const Size(320, 1400),
          devicePixelRatio: 1,
        );
        await tester.tap(find.byType(ExpansionTile));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (_screenshots) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/ui108_workload_$tag.png'),
          );
        }
      });
      testWidgets('ui108 planning divider $tag', (tester) async {
        final model = GoalFormCubit();
        await pumpScreen(
          tester,
          SingleChildScrollView(
            child: Column(
              children: [
                PlanningOptions(model: model),
                ElevatedButton(
                  onPressed: () {},
                  child: Text(ar ? 'إضافة هدف' : 'Add goal'),
                ),
              ],
            ),
          ),
          'ui108_planning_base_$tag',
          locale: Locale(ar ? 'ar' : 'en'),
          dark: dark,
          physicalSize: const Size(320, 1400),
          devicePixelRatio: 1,
        );
        await tester.tap(find.byType(ExpansionTile));
        await tester.pumpAndSettle();
        final tile = tester.widget<ExpansionTile>(find.byType(ExpansionTile));
        expect(tile.shape, const Border());
        expect(tester.takeException(), isNull);
        if (_screenshots) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/ui108_planning_$tag.png'),
          );
        }
        await model.close();
      });
    }
  }
  testWidgets('planning controls expanded Arabic narrow', (tester) async {
    final model = GoalFormCubit();
    await pumpScreen(
      tester,
      SingleChildScrollView(child: PlanningOptions(model: model)),
      'planning_options_base',
      locale: const Locale('ar'),
      physicalSize: const Size(320, 1100),
      devicePixelRatio: 1,
    );
    await tester.tap(find.byType(ExpansionTile));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilterChip).first);
    await tester.pumpAndSettle();
    expect(model.availableWeekdays, [1]);
    expect(tester.takeException(), isNull);
    if (_screenshots) {
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/planning_options_ar_320.png'),
      );
    }
    await model.close();
  });
  for (final language in ['ar', 'en']) {
    for (final dark in [false, true]) {
      for (final stage in PermissionStage.values) {
        testWidgets('ui110 permission ${stage.name} $language $dark', (
          tester,
        ) async {
          await pumpScreen(
            tester,
            SingleChildScrollView(child: ReminderPermissionCard(stage: stage)),
            'ui110_permission_${stage.name}_${language}_${dark ? 'dark' : 'light'}',
            dark: dark,
            locale: Locale(language),
            physicalSize: const Size(960, 1920),
          );
        });
      }
    }
  }

  testWidgets('goal reminder hours Arabic narrow', (tester) async {
    await pumpScreen(
      tester,
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => ThemeCubit()),
          BlocProvider(create: (_) => LocaleCubit()),
        ],
        child: const SingleChildScrollView(child: SettingsList()),
      ),
      'reminder_settings_base',
      locale: const Locale('ar'),
      physicalSize: const Size(320, 1100),
      devicePixelRatio: 1,
    );
    await tester.tap(find.byKey(const ValueKey('reminder-window')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    if (_screenshots) {
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/reminder_hours_ar_320.png'),
      );
    }
  });
  testWidgets('recovery suggestions require choice and second save', (
    tester,
  ) async {
    final now = DateTime.now();
    final model = GoalFormCubit(
      initialGoal: Goal(
        id: 'cap',
        title: 'cap',
        type: GoalType.quantitative,
        startDate: DateTime.utc(now.year, now.month, now.day),
        deadline: DateTime.utc(now.year, now.month, now.day),
        targetValue: 10,
        unit: 'pages',
        splitUnits: true,
        dailyCap: 2,
      ),
    );
    await pumpScreen(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => showPlanRecovery(context, model),
          child: const Text('راجع الخطة'),
        ),
      ),
      'recovery_before',
      locale: const Locale('ar'),
      physicalSize: const Size(320, 1100),
      devicePixelRatio: 1,
    );
    await tester.tap(find.text('راجع الخطة'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(model.targetValueController.text, '10');
    if (_screenshots) {
      await expectLater(
        find.byType(AlertDialog),
        matchesGoldenFile('goldens/recovery_options_ar_320.png'),
      );
    }
    await tester.tap(find.textContaining('استخدم هدف يسع المدة'));
    await tester.pumpAndSettle();
    expect(double.parse(model.targetValueController.text), 2);
    await model.close();
  });
  testWidgets('workload overview Arabic expanded', (tester) async {
    await pumpScreen(
      tester,
      const SingleChildScrollView(child: WorkloadPanel()),
      'workload_before',
      locale: const Locale('ar'),
      physicalSize: const Size(320, 1100),
      devicePixelRatio: 1,
    );
    await tester.tap(find.byType(ExpansionTile));
    await tester.pumpAndSettle();
    expect(find.textContaining('أهداف بدون تقدير وقت'), findsOneWidget);
    if (_screenshots) {
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/workload_ar_320.png'),
      );
    }
  });
  testWidgets('tiny quantity and converted unit details', (tester) async {
    await tester.runAsync(() async {
      final old = (await goalRepository.getGoals()).firstWhere(
        (g) => g.id == 'goal-reading',
      );
      await goalRepository.saveGoal(
        old.copyWith(targetValue: 1, currentValue: .3),
      );
    });
    await pumpScreen(
      tester,
      const GoalsDetailsBody(goalId: 'goal-reading'),
      'fractional_page',
      dark: true,
      physicalSize: const Size(390, 2100),
      devicePixelRatio: 1,
    );
    expect(find.textContaining('Less than 1'), findsWidgets);
  });
  testWidgets('unknown legacy progress screen', (tester) async {
    final old = (await tester.runAsync(
      goalRepository.getGoals,
    ))!.firstWhere((g) => g.id == 'goal-reading');
    await tester.runAsync(
      () => goalRepository.saveGoal(
        old.copyWith(needsReview: true, currentValue: 0),
      ),
    );
    await pumpScreen(
      tester,
      const GoalsDetailsBody(goalId: 'goal-reading'),
      'details_needs_review',
      dark: true,
      physicalSize: const Size(390, 2100),
      devicePixelRatio: 1,
    );
  });
  testWidgets('recurring multiple occurrences screen', (tester) async {
    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    await tester.runAsync(
      () => goalRepository.saveGoal(
        Goal(
          id: 'multi',
          title: 'Practice three times',
          type: GoalType.recurring,
          startDate: today,
          endDate: today.add(const Duration(days: 2)),
          frequency: 3,
          period: GoalPeriod.daily,
          targetValue: 9,
        ),
      ),
    );
    await pumpScreen(
      tester,
      const GoalsDetailsBody(goalId: 'multi'),
      'details_recurring',
      dark: true,
      physicalSize: const Size(390, 2100),
      devicePixelRatio: 1,
    );
  });

  testWidgets('daily actions Arabic unit labels', (tester) async {
    await tester.runAsync(() async {
      for (final g in await goalRepository.getGoals()) {
        await goalRepository.saveGoal(
          g.copyWith(
            title: g.id == 'goal-reading'
                ? 'قراءة الكتاب'
                : g.id == 'goal-habit'
                ? 'عادة تمارين الإطالة'
                : 'المشي',
          ),
        );
      }
    });
    await pumpScreen(
      tester,
      const DailyActionsBody(),
      'daily_actions_ar',
      locale: const Locale('ar'),
    );
    expect(find.textContaining('إجراء'), findsWidgets);
  });
  testWidgets('daily actions screen', (tester) async {
    await pumpScreen(tester, const DailyActionsBody(), 'daily_actions');
  });

  testWidgets('settings screen', (tester) async {
    await pumpScreen(
      tester,
      MultiBlocProvider(
        providers: [
          BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
          BlocProvider<LocaleCubit>(create: (_) => LocaleCubit()),
        ],
        child: const SingleChildScrollView(child: SettingsList()),
      ),
      'settings',
    );
  });

  testWidgets('goal details screen', (tester) async {
    await pumpScreen(
      tester,
      const GoalsDetailsBody(goalId: 'goal-reading'),
      'goal_details',
    );
  });

  testWidgets('home screen, dark theme', (tester) async {
    await pumpScreen(tester, const HomeBody(), 'home_dark', dark: true);
  });

  testWidgets('settings dark Arabic', (tester) async {
    await pumpScreen(
      tester,
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => ThemeCubit()),
          BlocProvider(create: (_) => LocaleCubit()),
        ],
        child: const SingleChildScrollView(child: SettingsList()),
      ),
      'settings_ar_dark',
      locale: const Locale('ar'),
      dark: true,
    );
  });
  testWidgets('settings screen, Arabic RTL', (tester) async {
    await pumpScreen(
      tester,
      MultiBlocProvider(
        providers: [
          BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
          BlocProvider<LocaleCubit>(create: (_) => LocaleCubit()),
        ],
        child: const SingleChildScrollView(child: SettingsList()),
      ),
      'settings_ar',
      locale: const Locale('ar'),
    );
  });

  testWidgets('goal details screen, Arabic RTL', (tester) async {
    await pumpScreen(
      tester,
      const GoalsDetailsBody(goalId: 'goal-reading'),
      'goal_details_ar',
      locale: const Locale('ar'),
      // Noto Sans Arabic's line metrics are ~1px taller than Roboto's;
      // the extra height keeps the capture overflow-free. On a device
      // the lower section scrolls.
      physicalSize: const Size(1170, 2600),
    );
  });

  testWidgets('activity chart widget', (tester) async {
    tester.view.physicalSize = const Size(1170, 700);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final today = DateTime(2026, 11, 23);
    final days = List.generate(14, (i) {
      final date = today.subtract(Duration(days: 13 - i));
      final isFuture = date.isAfter(today);
      final missed = i == 5 || i == 9;
      return DayActivity(
        date: date,
        planned: 10,
        completed: isFuture
            ? 0
            : (missed ? 0 : (i.isEven ? 10 : (i % 3 == 0 ? 15 : 7))),
        hasMissed: missed,
        isFuture: isFuture,
      );
    });
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light().copyWith(
          textTheme: AppTheme.light().textTheme.apply(fontFamily: 'Roboto'),
        ),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: GoalActivityChart(days: days),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    if (_screenshots) {
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/activity_chart.png'),
      );
    }
  });

  testWidgets('daily actions at 320px with 3x text', (tester) async {
    await pumpScreen(
      tester,
      const DailyActionsBody(),
      'daily_actions_narrow',
      physicalSize: const Size(320, 2200),
      devicePixelRatio: 1,
      textScale: 3,
    );
  });
}
