import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:trajectory/l10n/app_localizations.dart';
import 'package:trajectory/core/utils/date_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/active_goals_tile.dart';
import 'package:trajectory/features/Home/presentation/views/widgets/welcome_widget.dart';

void main() {
  test('all twelve header month abbreviations are exactly three letters', () {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    for (var i = 0; i < months.length; i++) {
      expect(formatHeaderDate(DateTime(2026, i + 1, 23)), '${months[i]} 23');
      expect(months[i].length, 3);
    }
  });
  test('all twelve Arabic header months are full and distinct', () {
    const months = [
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر',
    ];
    expect(months.toSet(), hasLength(12));
    for (var i = 0; i < 12; i++) {
      expect(
        formatHeaderDate(DateTime(2026, i + 1, 23), locale: 'ar'),
        '23 ${months[i]}',
      );
      expect(
        formatHeaderDate(DateTime(2026, i + 1, 23), locale: 'ar_EG'),
        '23 ${months[i]}',
      );
    }
  });
  testWidgets('Home header switches English Arabic English without restart', (
    tester,
  ) async {
    final locale = ValueNotifier(const Locale('en'));
    addTearDown(locale.dispose);
    await tester.pumpWidget(
      ValueListenableBuilder<Locale>(
        valueListenable: locale,
        builder: (context, value, child) => MaterialApp(
          locale: value,
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const Scaffold(body: WelcomeWidget()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final now = DateTime.now();
    expect(
      find.textContaining(formatHeaderDate(now), findRichText: true),
      findsWidgets,
    );
    locale.value = const Locale('ar');
    await tester.pumpAndSettle();
    expect(
      find.textContaining(
        formatHeaderDate(now, locale: 'ar'),
        findRichText: true,
      ),
      findsWidgets,
    );
    expect(
      find.textContaining(formatHeaderDate(now), findRichText: true),
      findsNothing,
    );
    expect(
      Directionality.of(tester.element(find.byType(WelcomeWidget))),
      TextDirection.rtl,
    );
    locale.value = const Locale('en');
    await tester.pumpAndSettle();
    expect(
      find.textContaining(formatHeaderDate(now), findRichText: true),
      findsWidgets,
    );
    expect(
      find.textContaining(
        formatHeaderDate(now, locale: 'ar'),
        findRichText: true,
      ),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets('goal card shows percentage once and no schedule labels', (
    tester,
  ) async {
    final now = DateTime.now();
    final goal = Goal(
      id: 'sample',
      title: 'test',
      type: GoalType.quantitative,
      startDate: now,
      deadline: now.add(const Duration(days: 30)),
      targetValue: 100,
      currentValue: 13,
      unit: 'pages',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ActiveGoalsTile(goal: goal)),
      ),
    );
    expect(find.text('13%'), findsOneWidget);
    expect(find.text('On track'), findsNothing);
    expect(find.text('Off track'), findsNothing);
    expect(find.text('At risk'), findsNothing);
    expect(find.text('Completed'), findsNothing);
  });
  testWidgets('behind-schedule goal has no Off track or At risk label', (
    tester,
  ) async {
    final now = DateTime.now();
    for (final elapsed in [10, 29]) {
      final goal = Goal(
        id: 'late',
        title: 'Late goal',
        type: GoalType.quantitative,
        startDate: now.subtract(Duration(days: elapsed)),
        deadline: now.add(const Duration(days: 1)),
        targetValue: 100,
        currentValue: 0,
        unit: 'pages',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ActiveGoalsTile(goal: goal)),
        ),
      );
      expect(find.text('Late goal'), findsOneWidget);
      expect(find.text('Off track'), findsNothing);
      expect(find.text('At risk'), findsNothing);
      expect(find.text('0%'), findsOneWidget);
    }
  });
  testWidgets('header abbreviates every English month to three letters', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: WelcomeWidget())),
    );
    final now = DateTime.now();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    expect(
      find.textContaining(
        '${months[now.month - 1]} ${now.day}',
        findRichText: true,
      ),
      findsWidgets,
    );
    expect(find.textContaining('November', findRichText: true), findsNothing);
  });
}
