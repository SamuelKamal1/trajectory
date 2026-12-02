import 'package:trajectory/core/motion/app_motion.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:trajectory/constant.dart';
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
        itemBuilder: (context, index) {
          final goal = goals[index];

          return GestureDetector(
            onTap: () {
              context.push(AppRouter.kDetails, extra: goal.id);
            },
            child: _GoalCard(goal: goal),
          );
        },
      ),
    );
  }
}

/// Owns its Theme dependency. A lazy itemBuilder must not capture a parent
/// context's scheme, or existing children keep their old surface on a switch.
class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.goal});
  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: AppMotion.of(context, AppMotion.short),
      key: ValueKey('goal-card-${goal.id}'),
      decoration: BoxDecoration(
        color: goal.isCompleted
            ? Color.alphaBlend(
                primaryColor.withValues(alpha: 0.06),
                scheme.surface,
              )
            : scheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: goal.isCompleted
              ? primaryColor.withValues(alpha: 0.35)
              : scheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
      margin: const EdgeInsets.only(bottom: 15),
      child: ActiveGoalsTile(goal: goal),
    );
  }
}
