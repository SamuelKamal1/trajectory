// Previews for the ongoing-habit change: the goals list, the habit details
// screen and the habit form, in Arabic and English.
//
//   flutter test test/ongoing_habit_preview_test.dart \
//     --dart-define=SCREENSHOTS=true --update-goldens
//
// Renders against a seeded real SQLite (ffi) database at phone size with the
// app's own themes and the test fonts, so the images show what a device
// shows. Outside SCREENSHOTS mode this is only a render smoke test.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trajectory/core/locale/localization_delegates.dart';
import 'package:trajectory/core/locale/locale_cubit.dart';
import 'package:trajectory/core/theme/app_theme.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/views/widgets/daily_actions_body.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/add_goal_bottom_sheet.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_body.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_details_body.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/habit_end_mode_field.dart';

const _screenshots = bool.fromEnvironment('SCREENSHOTS');

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final bytes = await File('test/fonts/Roboto.ttf').readAsBytes();
    final arabicBytes = await File('test/fonts/NotoSansArabic.ttf').readAsBytes();
    await (FontLoader(
      'Roboto',
    )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    await (FontLoader(
      'NotoSansArabic',
    )..addFont(Future.value(ByteData.sublistView(arabicBytes)))).load();
    await (FontLoader(
      'Ahem',
    )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    final flutterRoot = Platform.environment['FLUTTER_ROOT'] ?? '/tmp/flutter';
    final iconBytes = await File(
      '$flutterRoot/bin/cache/artifacts/material_fonts/'
      'MaterialIcons-Regular.otf',
    ).readAsBytes();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(Future.value(ByteData.sublistView(iconBytes)))).load();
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
      'trajectory-preview-${DateTime.now().microsecondsSinceEpoch}.db',
    );
    database = GoalDatabase(databasePath: databaseFile.path);
    goalRepository = SqliteGoalRepository(database: database);
    actionRepository = SqliteDailyActionRepository(database: database);

    final now = DateTime.now().toUtc();
    final today = DateTime.utc(now.year, now.month, now.day);
    final cubit = GoalCubit(
      repository: goalRepository,
      actionRepository: actionRepository,
    );
    // An ongoing habit that starts today: nothing is due yet, so the screens
    // show a dash instead of 100%.
    await cubit.addGoal(
      Goal(
        id: 'habit-ongoing',
        title: 'Read 20 pages',
        description: 'Every day, two sittings.',
        type: GoalType.recurring,
        startDate: today,
        frequency: 2,
        period: GoalPeriod.daily,
        durationMinutes: 20,
      ),
    );
    // A habit with an end date and real history: 7 of 10 past sessions done.
    await cubit.addGoal(
      Goal(
        id: 'habit-dated',
        title: 'Walk',
        type: GoalType.recurring,
        startDate: today.subtract(const Duration(days: 10)),
        endDate: today.add(const Duration(days: 20)),
        frequency: 1,
        period: GoalPeriod.daily,
        durationMinutes: 30,
      ),
    );
    final past = (await actionRepository.getForGoal('habit-dated'))
        .where((a) => a.actionDate.isBefore(today))
        .take(7);
    for (final action in past) {
      await actionRepository.complete(action.id);
    }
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
    Locale? locale,
    bool dark = false,
    bool capture = true,
    Size physicalSize = const Size(390, 844),
  }) async {
    tester.view.physicalSize = physicalSize;
    tester.view.devicePixelRatio = 1;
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
            locale: locale,
            supportedLocales: LocaleCubit.supported,
            localizationsDelegates: appLocalizationsDelegates,
            theme: (dark ? AppTheme.dark() : AppTheme.light()).copyWith(
              textTheme: (dark ? AppTheme.dark() : AppTheme.light()).textTheme
                  .apply(
                    fontFamily: locale?.languageCode == 'ar'
                        ? 'NotoSansArabic'
                        : 'Roboto',
                    fontFamilyFallback: const ['Roboto'],
                  ),
            ),
            home: Scaffold(body: body),
          ),
        ),
      );
      for (var i = 0; i < 12; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump(const Duration(milliseconds: 250));
      }
    });
    expect(tester.takeException(), isNull);
    if (_screenshots && capture) {
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/$goldenName.png'),
      );
    }
  }

  for (final lang in ['en', 'ar']) {
    final tag = lang == 'ar' ? 'ar' : 'en';

    testWidgets('ongoing habit list $tag', (tester) async {
      await pumpScreen(
        tester,
        const GoalsBody(),
        'ongoing_list_$tag',
        locale: Locale(lang),
      );
    });

    testWidgets('ongoing habit details $tag', (tester) async {
      await pumpScreen(
        tester,
        const GoalsDetailsBody(goalId: 'habit-ongoing'),
        'ongoing_details_$tag',
        locale: Locale(lang),
        physicalSize: const Size(390, 1900),
      );
    });

    testWidgets('today session rows $tag', (tester) async {
      await pumpScreen(
        tester,
        const DailyActionsBody(),
        'sessions_$tag',
        locale: Locale(lang),
        physicalSize: const Size(390, 900),
      );
      // The stored unit for a habit with a duration is the English word
      // 'minutes'; an Arabic screen must still read in Arabic.
      if (lang == 'ar') {
        expect(find.textContaining('دقيقة'), findsWidgets);
        expect(find.textContaining('minutes'), findsNothing);
      } else {
        expect(find.textContaining('minutes'), findsWidgets);
      }
    });

    testWidgets('ongoing habit form $tag', (tester) async {
      await pumpScreen(
        tester,
        Builder(
          builder: (c) => TextButton(
            onPressed: () => addGoalBottomSheet(c),
            child: const Text('open'),
          ),
        ),
        'ongoing_form_$tag',
        locale: Locale(lang),
        capture: false,
        physicalSize: const Size(390, 2400),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(lang == 'ar' ? 'متكرر' : 'Recurring').first,
      );
      await tester.pumpAndSettle();
      expect(find.byType(HabitEndModeField), findsOneWidget);
      await tester.ensureVisible(find.byType(HabitEndModeField));
      await tester.pumpAndSettle();
      if (_screenshots) {
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/ongoing_form_$tag.png'),
        );
      }
    });

    testWidgets('dated habit form $tag', (tester) async {
      await pumpScreen(
        tester,
        Builder(
          builder: (c) => TextButton(
            onPressed: () => addGoalBottomSheet(c),
            child: const Text('open'),
          ),
        ),
        'dated_form_$tag',
        locale: Locale(lang),
        capture: false,
        physicalSize: const Size(390, 2400),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(lang == 'ar' ? 'متكرر' : 'Recurring').first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(lang == 'ar' ? 'تاريخ الانتهاء' : 'End Date'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(HabitEndModeField));
      await tester.pumpAndSettle();
      if (_screenshots) {
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/dated_form_$tag.png'),
        );
      }
    });
  }
}
