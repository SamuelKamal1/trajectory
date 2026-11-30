import 'package:trajectory/core/widgets/planning_notice.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/core/widgets/app_snakbars.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/action_buttons.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/edit_goal_bottom_sheet.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_dialogs.dart';

class GoalsDetailsHeader extends StatelessWidget {
  const GoalsDetailsHeader({super.key, this.goal});

  final Goal? goal;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            goal?.title ?? context.l10n.goalDetails,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Styles.textStyle26(context).copyWith(
              fontSize: (MediaQuery.sizeOf(context).width * 0.065)
                  .clamp(20.0, 26.0)
                  .toDouble(),
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        Row(
          children: [
            if (goal?.type == GoalType.quantitative ||
                (goal?.needsReview ?? false))
              ActionButtons(
                icon: Icons.trending_up_rounded,
                onPressedAction: () async {
                  final progress = await showUpdateProgressDialog(
                    context,
                    goal!,
                  );
                  if (progress == null || !context.mounted) {
                    return;
                  }
                  await context.read<GoalCubit>().updateProgress(
                    goal!.id,
                    progress,
                  );
                  if (context.mounted) {
                    final progressError = context
                        .read<GoalCubit>()
                        .state
                        .errorMessage;
                    if (progressError != null) {
                      AppSnakbars.showError(
                        context,
                        message: context.l10n.planChanged,
                      );
                      return;
                    }
                    await context.read<DailyActionCubit>().recalculateGoal(
                      context.read<GoalCubit>().state.goals.firstWhere(
                        (current) => current.id == goal!.id,
                        orElse: () => goal!,
                      ),
                    );
                  }
                },
                iconSize: 24,
              ),
            ActionButtons(
              icon: Icons.edit_rounded,
              onPressedAction: goal == null || goal!.needsReview
                  ? null
                  : () async {
                      final updatedGoal = await editGoalBottomSheet(
                        context,
                        goal!,
                      );
                      if (updatedGoal != null && context.mounted) {
                        await context.read<GoalCubit>().updateGoal(updatedGoal);
                        if (context.mounted &&
                            context.read<GoalCubit>().state.errorMessage ==
                                null) {
                          await context
                              .read<DailyActionCubit>()
                              .recalculateGoal(
                                context
                                    .read<GoalCubit>()
                                    .state
                                    .goals
                                    .firstWhere((g) => g.id == updatedGoal.id),
                              );
                        }
                      }
                      if (updatedGoal == null || !context.mounted) {
                        return;
                      }
                      final goalError = context
                          .read<GoalCubit>()
                          .state
                          .errorMessage;
                      final actionError = context
                          .read<DailyActionCubit>()
                          .state
                          .errorMessage;
                      final error =
                          goalError != null &&
                              goalError.contains('historyUnitLocked')
                          ? context.l10n.historyUnitLocked
                          : goalError?.contains('planInfeasible') == true
                          ? (goal!.type == GoalType.quantitative
                              ? context.l10n.quantityPlanInfeasible
                              : context.l10n.planInfeasible)
                          : goalError ?? actionError;
                      if (error == null) {
                        AppSnakbars.showSuccess(
                          context,
                          message: context.l10n.goalUpdatedSuccess,
                        );
                      } else {
                        if (error == context.l10n.planInfeasible ||
                            error == context.l10n.quantityPlanInfeasible) {
                          PlanningNotice.show(context, error);
                        } else {
                          AppSnakbars.showError(context, message: error);
                        }
                      }
                    },
              iconSize: 24,
            ),
            ActionButtons(
              icon: Icons.arrow_forward_ios_rounded,
              onPressedAction: () {
                Navigator.of(context).pop();
              },
              iconSize: 22,
            ),
          ],
        ),
      ],
    );
  }
}
