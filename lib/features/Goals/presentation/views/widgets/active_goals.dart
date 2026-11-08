import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:trajectory/core/utils/app_router.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/active_goals_tile.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';

class ActiveGoals extends StatelessWidget {
  const ActiveGoals({super.key, required this.goals});

  final List<Goal> goals;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: ListView.builder(
        itemCount: goals.length,
        itemBuilder: (context, index) => GestureDetector(
          onTap: () {
            // Handle goal tap
            context.push(AppRouter.kDetails, extra: goals[index].id);
          },
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
            margin: const EdgeInsets.only(bottom: 15),
            child: ActiveGoalsTile(goal: goals[index]),
          ),
        ),
      ),
    );
  }
}
