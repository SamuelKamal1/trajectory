import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/active_goals.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_banner.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_filter_row.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_header.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_state.dart';

class GoalsBody extends StatefulWidget {
  const GoalsBody({super.key});

  @override
  State<GoalsBody> createState() => _GoalsBodyState();
}

class _GoalsBodyState extends State<GoalsBody> {
  final GoalCubit _cubit = GoalCubit();

  final List<String> _filters = ['All', 'On Track', 'Off Track', 'At Risk'];

  @override
  void initState() {
    super.initState();
    _cubit.loadGoals();
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<GoalCubit, GoalState>(
      bloc: _cubit,
      builder: (context, state) => SafeArea(
        child: Padding(
          padding: padding,
          child: Column(
            children: [
              GoalsHeaderText(onGoalAdded: _cubit.addGoal),
              GoalsFilterRow(
                filters: _filters,
                selectedIndex: state.selectedFilter,
                onSelected: _cubit.selectFilter,
              ),
              const SizedBox(height: 20),
              GoalsBanner(goals: state.goals),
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
              else
                ActiveGoals(goals: state.goals),
            ],
          ),
        ),
      ),
    );
  }
}
