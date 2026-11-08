import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/active_goals.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_banner.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_filter_row.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_header.dart';
import 'package:trajectory/features/Goals/presentation/viewmodels/goal_view_model.dart';

class GoalsBody extends StatefulWidget {
  const GoalsBody({super.key});

  @override
  State<GoalsBody> createState() => _GoalsBodyState();
}

class _GoalsBodyState extends State<GoalsBody> {
  int _selectedIndex = 0;
  final GoalViewModel _viewModel = GoalViewModel();

  final List<String> _filters = ['All', 'On Track', 'Off Track', 'At Risk'];

  @override
  void initState() {
    super.initState();
    _viewModel.loadGoals();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _viewModel,
      builder: (context, _) => SafeArea(
        child: Padding(
          padding: padding,
          child: Column(
            children: [
              GoalsHeaderText(onGoalAdded: _viewModel.addGoal),
              GoalsFilterRow(
                filters: _filters,
                selectedIndex: _selectedIndex,
                onSelected: (index) => setState(() => _selectedIndex = index),
              ),
              const SizedBox(height: 20),
              GoalsBanner(goals: _viewModel.goals),
              const SizedBox(height: 20),
              if (_viewModel.errorMessage != null)
                Text(_viewModel.errorMessage!)
              else if (_viewModel.isLoading)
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
                ActiveGoals(goals: _viewModel.goals),
            ],
          ),
        ),
      ),
    );
  }
}
