import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/empty_value.dart';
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
        // Buckets count only goals currently being worked on: a
        // completed goal must not inflate "on track", and only those
        // goals count toward the overall average. Finished goals get
        // their own Completed bucket.
        final onTrackCount = state.countWithStatus(
          GoalScheduleStatus.onTrack,
        );
        final atRiskCount = state.countWithStatus(GoalScheduleStatus.atRisk);
        final offTrackCount = state.countWithStatus(
          GoalScheduleStatus.offTrack,
        );
        final completedCount = state.completedGoals.length;
        final countedGoals = state.averagedGoals;
        // Only habits with nothing due yet: there is no average to show.
        final noAverage =
            countedGoals.isEmpty && state.summaryCountedGoals.isNotEmpty;
        final overallProgress = countedGoals.isEmpty
            ? 0.0
            : countedGoals.fold<double>(
                    0,
                    (total, goal) => total + goal.progress,
                  ) /
                  countedGoals.length;

        return SafeArea(
          child: Padding(
            padding: padding,
            child: Column(
              children: [
                const WelcomeWidget(),
                if (state.goals.any((g) => g.needsReview))
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(context.l10n.progressNeedsReview),
                  ),
                const SizedBox(height: 20),
                SummaryBox(
                  progress: overallProgress,
                  progressLabel: noAverage ? emptyValueDash : null,
                  content: OverallText(
                    onTrackCount: onTrackCount,
                    atRiskCount: atRiskCount,
                    offTrackCount: offTrackCount,
                    completedCount: completedCount,
                  ),
                  title: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      context.l10n.overallProgress,
                      style: Styles.textStyle14(context),
                    ),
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
                            ? Center(child: Text(context.l10n.noActiveGoals))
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
