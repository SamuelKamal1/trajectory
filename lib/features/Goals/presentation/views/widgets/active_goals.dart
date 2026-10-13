import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:trajectory/core/utils/app_router.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/active_goals_tile.dart';

class ActiveGoals extends StatelessWidget {
  const ActiveGoals({super.key});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: ListView.builder(
        itemCount: 5,
        itemBuilder: (context, index) => GestureDetector(
          onTap: () {
            // Handle goal tap
            context.push(AppRouter.kDetails);
          },
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
            margin: const EdgeInsets.only(bottom: 15),
            child: const ActiveGoalsTile(),
          ),
        ),
      ),
    );
  }
}
