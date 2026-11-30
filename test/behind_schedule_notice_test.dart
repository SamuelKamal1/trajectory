// Behind-schedule indicator: pace math against start/deadline, and the
// Today-screen notice rendering in English and Arabic at 320px.
import 'package:material_ui/material_ui.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trajectory/core/locale/localization_delegates.dart';
import 'package:trajectory/core/locale/locale_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/views/widgets/behind_schedule_notice.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';

void main() {
  // Goals store the user's local calendar date as a UTC midnight, so
  // take the local calendar day and re-encode it as UTC.
  final nowLocal = DateTime.now();
  final now = DateTime(nowLocal.year, nowLocal.month, nowLocal.day);
  final today = DateTime.utc(nowLocal.year, nowLocal.month, nowLocal.day);
  final start = today.subtract(const Duration(days: 5));

  Goal quant({
    String id = 'g1',
    double target = 12,
    double current = 0,
    int durationDays = 12,
    List<int> availableWeekdays = const [],
    GoalStatus status = GoalStatus.active,
    DateTime? startDate,
  }) {
    final s = startDate ?? start;
    return Goal(
      id: id,
      title: 'Watch course videos',
      type: GoalType.quantitative,
      startDate: s,
      deadline: s.add(Duration(days: durationDays - 1)),
      targetValue: target,
      currentValue: current,
      unit: 'videos',
      availableWeekdays: availableWeekdays,
      status: status,
    );
  }

  group('behindScheduleGoals', () {
    test('flags a goal behind its linear pace', () {
      // 6 of 12 days elapsed -> 6 videos expected, 2 done -> behind by 4.
      final behind = behindScheduleGoals([quant(current: 2)], now);
      expect(behind, hasLength(1));
      expect(behind.single.behind, closeTo(4, 0.01));
    });

    test('on-pace and ahead goals are not flagged', () {
      expect(behindScheduleGoals([quant(current: 6)], now), isEmpty);
      expect(behindScheduleGoals([quant(current: 12)], now), isEmpty);
    });

    test('skips habits, completed goals and goals not started yet', () {
      final habit = Goal(
        id: 'h1',
        title: 'Gym',
        type: GoalType.recurring,
        startDate: start,
        endDate: start.add(const Duration(days: 11)),
        frequency: 1,
        period: GoalPeriod.daily,
      );
      final future = quant(
        id: 'g2',
        startDate: DateTime(
          today.year,
          today.month,
          today.day,
        ).add(const Duration(days: 2)),
      );
      final done = quant(id: 'g3', current: 12, status: GoalStatus.completed);
      expect(behindScheduleGoals([habit, future, done], now), isEmpty);
    });

    test('pace counts only available weekdays', () {
      final goal = quant(current: 0, availableWeekdays: const [6]);
      var total = 0;
      var elapsed = 0;
      for (
        var day = goal.startDate;
        !day.isAfter(goal.deadline!);
        day = day.add(const Duration(days: 1))
      ) {
        if (day.weekday == 6) {
          total++;
          if (!day.isAfter(today)) elapsed++;
        }
      }
      final result = behindScheduleGoals([goal], now);
      if (elapsed == 0 || total == 0) {
        expect(result, isEmpty);
      } else {
        expect(result.single.behind, closeTo(12 * elapsed / total, .001));
      }
    });
  });

  Future<void> pumpNotice(
    WidgetTester tester,
    List<Goal> goals, {
    Locale locale = const Locale('en'),
  }) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: LocaleCubit.supported,
        localizationsDelegates: appLocalizationsDelegates,
        home: Scaffold(
          body: SingleChildScrollView(
            child: BehindScheduleNotice(
              goals: goals,
              plan: const DailyActionState(
                status: DailyActionStatusState.loaded,
                infeasibleGoalIds: {'g1'},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  }

  testWidgets('notice shows goal and amount in English', (tester) async {
    await pumpNotice(tester, [quant(current: 2)]);
    expect(find.text('Plan needs attention'), findsOneWidget);
    expect(find.textContaining('Watch course videos'), findsOneWidget);
    expect(
      find.textContaining('cannot fit all remaining work'),
      findsOneWidget,
    );
  });

  testWidgets('notice shows Arabic strings and hides when on pace', (
    tester,
  ) async {
    await pumpNotice(tester, [quant(current: 2)], locale: const Locale('ar'));
    expect(find.text('الخطة محتاجة تعديل'), findsOneWidget);
    expect(find.textContaining('Watch course videos'), findsOneWidget);

    await pumpNotice(tester, [quant(current: 6)], locale: const Locale('ar'));
    expect(find.text('الخطة محتاجة تعديل'), findsNothing);
  });
}
