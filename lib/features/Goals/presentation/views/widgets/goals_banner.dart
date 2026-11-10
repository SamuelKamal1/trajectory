import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/image_cache.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';

class GoalsBanner extends StatelessWidget {
  const GoalsBanner({super.key, required this.goals});

  final List<Goal> goals;

  @override
  Widget build(BuildContext context) {
    final imageSize = (MediaQuery.sizeOf(context).width * 0.3).clamp(
      80.0,
      140.0,
    );
    final activeGoals = goals
        .where((goal) => goal.status == GoalStatus.active)
        .length;
    final completedGoals = goals.where((goal) => goal.isCompleted).length;
    final progress = goals.isEmpty
        ? 0
        : goals.fold<double>(0, (total, goal) => total + goal.progress) /
              goals.length;

    return Container(
      decoration: BoxDecoration(
        color: primaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      padding: const EdgeInsets.all(15),
      child: Row(
        children: [
          Image(
            width: imageSize,
            height: imageSize,
            image: AppImageCache.asset(AppImageCache.goalsAsset),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  goals.isEmpty
                      ? 'No goals yet.'
                      : 'You have $activeGoals active '
                            '${activeGoals == 1 ? 'goal' : 'goals'}.',
                  style: Styles.textStyle14,
                ),
                const SizedBox(height: 10),
                Text(
                  goals.isEmpty
                      ? 'Create your first goal and start building your future!'
                      : '$completedGoals completed • '
                            '${(progress * 100).round()}% average progress',
                  style: Styles.textStyle12.copyWith(color: Colors.black54),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
