import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/core/widgets/day_refresh.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';

class FakeGoals extends GoalCubit {
  int loads = 0;
  @override
  Future<void> loadGoals() async {
    loads++;
  }
}

class FakeActions extends DailyActionCubit {
  int loads = 0;
  @override
  Future<void> loadToday() async {
    loads++;
  }
}

void main() {
  testWidgets('midnight timer refreshes once without real overnight wait', (
    tester,
  ) async {
    final g = FakeGoals();
    final a = FakeActions();
    final now = DateTime(2026, 11, 23, 23, 59, 58);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<GoalCubit>.value(value: g),
          BlocProvider<DailyActionCubit>.value(value: a),
        ],
        child: DayRefresh(now: () => now, child: const SizedBox()),
      ),
    );
    await tester.pump(const Duration(seconds: 4));
    expect(a.loads, 1);
    expect(g.loads, 1);
    await tester.pumpWidget(const SizedBox());
    await g.close();
    await a.close();
  });
  testWidgets('resume refreshes actions and goals and timer is disposed', (
    tester,
  ) async {
    final g = FakeGoals();
    final a = FakeActions();
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<GoalCubit>.value(value: g),
          BlocProvider<DailyActionCubit>.value(value: a),
        ],
        child: const DayRefresh(child: SizedBox()),
      ),
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(a.loads, 1);
    expect(g.loads, 1);
    await tester.pumpWidget(const SizedBox());
    await g.close();
    await a.close();
  });
}
