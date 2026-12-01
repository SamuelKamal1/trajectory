import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/localization_delegates.dart';
import 'package:trajectory/core/utils/quantity_display.dart';
import 'package:trajectory/core/locale/locale_cubit.dart';
import 'package:trajectory/core/theme/app_theme.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_form_cubit.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_form_state.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/active_goals_tile.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/details_summary_box.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_date_field.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/recurring_goal_fields.dart';

ThemeData _withFont(ThemeData base, String lang) => base.copyWith(
  textTheme: base.textTheme.apply(
    fontFamily: lang == 'ar' ? 'NotoSansArabic' : 'Roboto',
  ),
);

DateTime today() {
  final now = DateTime.now();
  return DateTime.utc(now.year, now.month, now.day);
}

Goal ongoingHabit({int dueSessions = 0, double rate = 0}) {
  return Goal(
    id: 'habit-1',
    title: 'Read',
    type: GoalType.recurring,
    startDate: today(),
    frequency: 2,
    period: GoalPeriod.daily,
    adherenceRate: rate,
    adherenceDueSessions: dueSessions,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    Future<void> load(String family, String path) async {
      final bytes = await File(path).readAsBytes();
      await (FontLoader(
        family,
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }

    await load('Roboto', 'test/fonts/Roboto.ttf');
    await load('NotoSansArabic', 'test/fonts/NotoSansArabic.ttf');
    final icons = File(
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/'
      'material_fonts/MaterialIcons-Regular.otf',
    );
    if (icons.existsSync()) {
      await load('MaterialIcons', icons.path);
    }
  });

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    String lang = 'en',
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(lang),
        supportedLocales: LocaleCubit.supported,
        localizationsDelegates: appLocalizationsDelegates,
        theme: _withFont(AppTheme.light(), lang),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: SingleChildScrollView(child: child),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('habit form', () {
    testWidgets('starts on ongoing with no end date field', (tester) async {
      final cubit = GoalFormCubit(initialType: GoalType.recurring);
      addTearDown(cubit.close);
      await pump(
        tester,
        BlocBuilder<GoalFormCubit, GoalFormState>(
          bloc: cubit,
          builder: (context, state) =>
              Form(child: RecurringGoalFields(viewModel: cubit)),
        ),
      );

      expect(cubit.endDate, isNull);
      expect(find.text('Ongoing'), findsOneWidget);
      expect(find.text('End Date'), findsOneWidget);
      expect(find.byType(GoalDateField), findsOneWidget);

      final chips = tester
          .widgetList<ChoiceChip>(find.byType(ChoiceChip))
          .toList();
      expect(chips.length, 2);
      expect(chips.first.selected, isTrue);
      expect(chips.last.selected, isFalse);
    });

    testWidgets('choosing a date reveals the end date field', (tester) async {
      final cubit = GoalFormCubit(initialType: GoalType.recurring);
      addTearDown(cubit.close);
      await pump(
        tester,
        BlocBuilder<GoalFormCubit, GoalFormState>(
          bloc: cubit,
          builder: (context, state) =>
              Form(child: RecurringGoalFields(viewModel: cubit)),
        ),
      );

      await tester.tap(find.text('End Date'));
      await tester.pumpAndSettle();

      expect(cubit.endDate, today().add(const Duration(days: 30)));
      expect(find.byType(GoalDateField), findsNWidgets(2));

      await tester.tap(find.text('Ongoing'));
      await tester.pumpAndSettle();

      expect(cubit.endDate, isNull);
      expect(find.byType(GoalDateField), findsOneWidget);
    });

    testWidgets('a habit with no end date can be created', (tester) async {
      final cubit = GoalFormCubit(initialType: GoalType.recurring);
      addTearDown(cubit.close);
      await pump(
        tester,
        BlocBuilder<GoalFormCubit, GoalFormState>(
          bloc: cubit,
          builder: (context, state) =>
              Form(child: RecurringGoalFields(viewModel: cubit)),
        ),
      );

      cubit.titleController.text = 'Read';
      cubit.frequencyController.text = '2';
      cubit.setPeriod(GoalPeriod.daily);
      cubit.setStartDate(today());

      final goal = cubit.createGoal();
      expect(goal.endDate, isNull);
      expect(goal.type, GoalType.recurring);
      cubit.validatePlan(goal);
    });

    testWidgets('Arabic labels the ongoing chip', (tester) async {
      final cubit = GoalFormCubit(initialType: GoalType.recurring);
      addTearDown(cubit.close);
      await pump(
        tester,
        BlocBuilder<GoalFormCubit, GoalFormState>(
          bloc: cubit,
          builder: (context, state) =>
              Form(child: RecurringGoalFields(viewModel: cubit)),
        ),
        lang: 'ar',
      );

      expect(find.text('مستمر'), findsOneWidget);
    });
  });

  group('session rows', () {
    testWidgets('Arabic labels a session duration in Arabic', (tester) async {
      await pump(
        tester,
        Builder(
          builder: (context) => Text(quantityDisplay(context, 20, 'minutes')),
        ),
        lang: 'ar',
      );

      expect(find.text('20 دقيقة'), findsOneWidget);
      expect(find.textContaining('minutes'), findsNothing);
    });

    testWidgets('English keeps the duration unchanged', (tester) async {
      await pump(
        tester,
        Builder(
          builder: (context) => Text(quantityDisplay(context, 20, 'minutes')),
        ),
      );

      expect(find.text('20 minutes'), findsOneWidget);
    });
  });

  group('screens', () {
    testWidgets('details shows a dash instead of 100%', (tester) async {
      await pump(tester, DetailsSummaryBox(goal: ongoingHabit()));

      expect(find.text('—'), findsNWidgets(3));
      expect(find.text('100%'), findsNothing);
    });

    testWidgets('details shows the rate once sessions were due', (tester) async {
      await pump(
        tester,
        DetailsSummaryBox(goal: ongoingHabit(dueSessions: 4, rate: 0.5)),
      );

      expect(find.text('50%'), findsNWidgets(3));
      expect(find.text('—'), findsNothing);
    });

    testWidgets('the goals tile shows a dash and ongoing', (tester) async {
      await pump(tester, ActiveGoalsTile(goal: ongoingHabit()));

      expect(find.text('—'), findsOneWidget);
      expect(find.text('Ongoing'), findsOneWidget);
      expect(find.text('0%'), findsNothing);
    });
  });
}
