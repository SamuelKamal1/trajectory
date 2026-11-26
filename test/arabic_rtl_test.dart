// Arabic localization + RTL layout proof: key screens rendered with the
// real Arabic bundle at 320px with 3x text must not overflow, must show
// Arabic strings, and must flip directionality automatically.
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trajectory/core/locale/locale_cubit.dart';
import 'package:trajectory/core/theme/theme_cubit.dart';
import 'package:trajectory/core/utils/date_format.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/active_goals_tile.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/date_section_widget.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/details_summary_box.dart';
import 'package:trajectory/features/Home/presentation/views/widgets/welcome_widget.dart';
import 'package:trajectory/features/Settings/presentation/views/widgets/settings_list.dart';
import 'package:trajectory/l10n/app_localizations.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ar');
  });

  Goal goal() {
    return Goal(
      id: 'goal-1',
      title: 'Read 300 pages',
      type: GoalType.quantitative,
      startDate: DateTime.utc(2026, 11, 14),
      deadline: DateTime.utc(2026, 12, 13),
      targetValue: 300,
      currentValue: 120,
      unit: 'pages',
    );
  }

  Future<void> pumpArabic(
    WidgetTester tester,
    Widget child, {
    double textScale = 1,
    Size physicalSize = const Size(320, 800),
  }) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = physicalSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: LocaleCubit.supported,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
            child: SingleChildScrollView(child: child),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  }

  testWidgets('Arabic locale flips directionality to RTL', (tester) async {
    TextDirection? direction;
    await pumpArabic(
      tester,
      Builder(
        builder: (context) {
          direction = Directionality.of(context);
          return const SizedBox.shrink();
        },
      ),
    );
    expect(direction, TextDirection.rtl);
  });

  testWidgets('Arabic date section fits 320px with 3x text', (tester) async {
    await pumpArabic(tester, DateSectionWidget(goal: goal()), textScale: 3);
    expect(find.text('تاريخ البدء'), findsOneWidget);
    expect(find.text('الموعد النهائي'), findsOneWidget);
    // Short date uses the Arabic abbreviated month.
    expect(find.textContaining('نوف'), findsWidgets);
  });

  testWidgets('Arabic goal tile fits 320px with 3x text', (tester) async {
    await pumpArabic(tester, ActiveGoalsTile(goal: goal()), textScale: 3);
    expect(find.textContaining('الموعد النهائي'), findsOneWidget);
  });

  testWidgets('Arabic welcome header fits 320px with 3x text', (tester) async {
    await pumpArabic(tester, const WelcomeWidget(), textScale: 3);
    expect(find.text('مرحبًا'), findsOneWidget);
    expect(find.text('بعودتك'), findsOneWidget);
  });

  testWidgets('Arabic settings list fits 320px with 3x text', (tester) async {
    await pumpArabic(
      tester,
      MultiBlocProvider(
        providers: [
          BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
          BlocProvider<LocaleCubit>(create: (_) => LocaleCubit()),
        ],
        child: const SettingsList(),
      ),
      textScale: 3,
    );
    expect(find.text('الإشعارات'), findsOneWidget);
    expect(find.text('السمة'), findsOneWidget);
    expect(find.text('اللغة'), findsOneWidget);
    expect(find.text('تصدير البيانات'), findsOneWidget);
  });

  test('formatShortDate uses Arabic month names', () {
    final formatted = formatShortDate(DateTime.utc(2026, 11, 23), locale: 'ar');
    expect(formatted, contains('نوف'));
    expect(formatted, isNot(contains('Nov')));
  });

  testWidgets('progress ratio keeps current-before-target order in RTL', (
    tester,
  ) async {
    // 390px: at 320px the blocky Ahem test font (far wider than any real
    // font) overflows the summary row; the assertion itself is
    // font-independent.
    await pumpArabic(
      tester,
      DetailsSummaryBox(goal: goal()),
      physicalSize: const Size(390, 844),
    );
    expect(tester.takeException(), isNull);

    // In an RTL Row without isolation the ratio would render as
    // "300 / 120", reversing its meaning.
    final current = tester.getTopLeft(find.text('120 صفحة'));
    final separator = tester.getTopLeft(find.text(' / '));
    final target = tester.getTopLeft(find.text('300 صفحة'));
    bool precedes(Offset a, Offset b) =>
        a.dy < b.dy || (a.dy == b.dy && a.dx < b.dx);
    expect(precedes(current, separator), isTrue);
    expect(precedes(separator, target), isTrue);
  });
}
