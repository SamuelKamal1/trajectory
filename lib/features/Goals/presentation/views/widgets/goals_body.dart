import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/active_goals.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_banner.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_filter_row.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_header_text.dart';

class GoalsBody extends StatefulWidget {
  const GoalsBody({super.key});

  @override
  State<GoalsBody> createState() => _GoalsBodyState();
}

class _GoalsBodyState extends State<GoalsBody> {
  int _selectedIndex = 0;

  final List<String> _filters = ['All', 'On Track', 'Off Track', 'At Risk'];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: padding,
        child: Column(
          children: [
            GoalsHeaderText(),
            GoalsFilterRow(
              filters: _filters,
              selectedIndex: _selectedIndex,
              onSelected: (index) => setState(() => _selectedIndex = index),
            ),
            const SizedBox(height: 20),
            const GoalsBanner(),
            const SizedBox(height: 20),
            const ActiveGoals(),
          ],
        ),
      ),
    );
  }
}
