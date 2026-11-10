import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/active_goals.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_banner.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_filter_row.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_header.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_state.dart';

class GoalsBody extends StatelessWidget {
  const GoalsBody({super.key});

  @override
  Widget build(BuildContext context) {
    const filters = ['All', 'On Track', 'Off Track', 'At Risk'];

    return BlocBuilder<GoalCubit, GoalState>(
      builder: (context, state) {
        final filteredGoals = state.filteredGoals;
        return SafeArea(
          child: Padding(
            padding: padding,
            child: Column(
              children: [
                GoalsHeaderText(
                  onGoalAdded: (goal) async {
                    await context.read<GoalCubit>().addGoal(goal);
                    if (context.mounted) {
                      await context.read<DailyActionCubit>().loadToday();
                    }
                  },
                ),
                GoalsFilterRow(
                  filters: filters,
                  selectedIndex: state.selectedFilter,
                  onSelected: context.read<GoalCubit>().selectFilter,
                ),
                const SizedBox(height: 20),
                GoalsBanner(goals: filteredGoals),
                const SizedBox(height: 20),
                if (state.errorMessage != null)
                  Text(state.errorMessage!)
                else if (state.isLoading)
                  SizedBox(
                    width: 42,
                    height: 42,
                    child: CircularProgressIndicator(
                      strokeWidth: 4,
                      strokeCap: StrokeCap.round,
                      color: primaryColor,
                      backgroundColor: primaryColor.withValues(alpha: 0.15),
                    ),
                  )
                else if (filteredGoals.isEmpty)
                  const Expanded(
                    child: Center(child: Text('No goals match this filter.')),
                  )
                else
                  ActiveGoals(goals: filteredGoals),
              ],
            ),
          ),
        );
      },
    );
  }
}
