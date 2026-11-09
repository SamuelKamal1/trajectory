import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_state.dart';
import 'package:trajectory/features/Home/presentation/views/widgets/active_goals_text_widget.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/active_goals_tile.dart';
import 'package:trajectory/core/widgets/summary_box_widget.dart';
import 'package:trajectory/features/Home/presentation/views/widgets/overall_text_widget.dart';
import 'package:trajectory/features/Home/presentation/views/widgets/welcome_widget.dart';

class HomeBody extends StatelessWidget {
  const HomeBody({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<GoalCubit, GoalState>(
      builder: (context, state) {
        final activeGoals = state.goals
            .where((goal) => goal.status == GoalStatus.active)
            .toList();
        final onTrackCount = state.goalsForFilter(1).length;
        final atRiskCount = state.goalsForFilter(3).length;
        final offTrackCount = state.goalsForFilter(2).length;
        final overallProgress = state.goals.isEmpty
            ? 0.0
            : state.goals.fold<double>(
                    0,
                    (total, goal) => total + goal.progress,
                  ) /
                  state.goals.length;

        return SafeArea(
          child: Padding(
            padding: padding,
            child: Column(
              children: [
                const WelcomeWidget(),
                const SizedBox(height: 20),
                SummaryBox(
                  progress: overallProgress,
                  content: OverallText(
                    onTrackCount: onTrackCount,
                    atRiskCount: atRiskCount,
                    offTrackCount: offTrackCount,
                  ),
                  title: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text('Overall Progress', style: Styles.textStyle14),
                  ),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: Column(
                    children: [
                      const ActiveGoalsText(),
                      const SizedBox(height: 10),
                      Expanded(
                        child: activeGoals.isEmpty
                            ? const Center(child: Text('No active goals yet.'))
                            : ListView.builder(
                                itemCount: activeGoals.length,
                                itemBuilder: (context, index) {
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 15),
                                    child: ActiveGoalsTile(
                                      goal: activeGoals[index],
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
