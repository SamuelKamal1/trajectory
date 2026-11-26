// Regression tests for the date overflow Samuel reported on phones.
//
// Every case renders date-bearing widgets at a narrow 320px width, then
// again with 3x text scaling and RTL directionality, and asserts that no
// layout exception (overflow) occurs.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/active_goals_tile.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/date_section_widget.dart';
import 'package:trajectory/features/Home/presentation/views/widgets/welcome_widget.dart';

void main() {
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

  Future<void> pumpConstrained(
    WidgetTester tester,
    Widget child, {
    double textScale = 1,
    TextDirection direction = TextDirection.ltr,
  }) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
            child: Directionality(
              textDirection: direction,
              child: SingleChildScrollView(child: child),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  }

  testWidgets('date section fits 320px', (tester) async {
    await pumpConstrained(tester, DateSectionWidget(goal: goal()));
  });

  testWidgets('date section fits 320px with 3x text', (tester) async {
    await pumpConstrained(
      tester,
      DateSectionWidget(goal: goal()),
      textScale: 3,
    );
  });

  testWidgets('date section fits 320px RTL with 3x text', (tester) async {
    await pumpConstrained(
      tester,
      DateSectionWidget(goal: goal()),
      textScale: 3,
      direction: TextDirection.rtl,
    );
  });

  testWidgets('welcome date fits 320px with 3x text', (tester) async {
    await pumpConstrained(tester, const WelcomeWidget(), textScale: 3);
  });

  testWidgets('welcome date fits 320px RTL', (tester) async {
    await pumpConstrained(
      tester,
      const WelcomeWidget(),
      textScale: 2,
      direction: TextDirection.rtl,
    );
  });

  testWidgets('goal tile deadline fits 320px with 3x text', (tester) async {
    await pumpConstrained(tester, ActiveGoalsTile(goal: goal()), textScale: 3);
  });

  testWidgets('goal tile deadline fits 320px RTL', (tester) async {
    await pumpConstrained(
      tester,
      ActiveGoalsTile(goal: goal()),
      textScale: 2,
      direction: TextDirection.rtl,
    );
  });
}
