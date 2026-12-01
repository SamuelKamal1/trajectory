import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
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
    // Average only goals currently being worked on; a completed goal
    // sitting at 100% must not lift the average. A habit with nothing due
    // yet has no rate at all, so it neither lifts nor drags the average.
    final countedGoals = goals
        .where(
          (g) =>
              !g.needsReview &&
              g.status == GoalStatus.active &&
              !g.showsAdherenceDash,
        )
        .toList();
    final progress = countedGoals.isEmpty
        ? 0
        : countedGoals.fold<double>(
                0,
                (total, goal) => total + goal.progress,
              ) /
              countedGoals.length;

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
                      ? context.l10n.noGoalsYet
                      : context.l10n.activeGoalsCount(activeGoals),
                  style: Styles.textStyle14(context),
                ),
                const SizedBox(height: 10),
                Text(
                  goals.any((g) => g.needsReview)
                      ? context.l10n.needsReview
                      : goals.isEmpty
                      ? context.l10n.createFirstGoal
                      : countedGoals.isEmpty
                      ? context.l10n.completedSummaryNoAverage(completedGoals)
                      : context.l10n.completedSummary(
                          completedGoals,
                          (progress * 100).round(),
                        ),
                  style: Styles.textStyle12(
                    context,
                  ).copyWith(color: Theme.of(context).colorScheme.onSurface),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
