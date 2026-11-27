import 'package:trajectory/core/widgets/app_snakbars.dart';
import 'package:trajectory/core/widgets/planning_style.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/Goals/domain/models/daily_action.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';

Future<void> changeActionSkip(
  BuildContext context,
  DailyAction action, {
  bool undo = false,
}) async {
  final cubit = context.read<DailyActionCubit>();
  final goals = context.read<GoalCubit>();
  final l = context.l10n;
  try {
    final plan = await cubit.previewSkip(action.id, undo: undo);
    if (!context.mounted) return;
    String? approvedEnd;
    if (plan?.extendsDeadline ?? false) {
      final date = (plan!.goal.deadline ?? plan.goal.endDate)!;
      final formatted = MaterialLocalizations.of(
        context,
      ).formatMediumDate(date);
      final yes = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Theme.of(ctx).colorScheme.surface,
          shape: PlanningStyle.shape(ctx),
          title: Text(l.skipExtendTitle),
          content: Text(l.skipExtendMessage(formatted)),
          actions: [
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: PlanningStyle.accent(ctx),
              ),
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.cancel),
            ),
            FilledButton(
              style: PlanningStyle.button(ctx),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l.skipExtendConfirm),
            ),
          ],
        ),
      );
      if (yes != true) return;
      approvedEnd = date.toIso8601String();
    }
    if (undo) {
      await cubit.undoSkip(action.id, approvedEnd: approvedEnd);
    } else {
      await cubit.skipAction(action.id, approvedEnd: approvedEnd);
    }
    await goals.loadGoals();
    if (!context.mounted) return;
    final error = cubit.state.errorMessage;
    if (error != null) {
      AppSnakbars.showError(
        context,
        message: error.contains('planInfeasible')
            ? l.planInfeasible
            : error.contains('goalNotActive')
            ? l.goalNotActive
            : error.contains('progressNeedsReview')
            ? l.progressNeedsReview
            : l.planChanged,
      );
    } else {
      // The tile that started this skip can be unmounted by the reload
      // above, so the snackbar's undo must not reuse its context. The
      // Navigator's context outlives any tile and still reaches the
      // cubits (they sit above the app) and showDialog.
      final navigator = Navigator.of(context);
      AppSnakbars.showSuccess(
        context,
        message: undo ? l.skipUndone : l.skipSaved,
        action: undo
            ? null
            : SnackBarAction(
                label: l.undoSkip,
                textColor: Colors.white,
                onPressed: () =>
                    changeActionSkip(navigator.context, action, undo: true),
              ),
        duration: const Duration(seconds: 7),
      );
    }
  } catch (_) {
    if (context.mounted) {
      AppSnakbars.showError(context, message: l.planChanged);
    }
  }
}
