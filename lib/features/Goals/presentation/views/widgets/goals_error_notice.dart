import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:trajectory/core/widgets/planning_style.dart';

/// Non-blocking feedback. Retrying reloads saved goals, never repeats an edit.
class GoalsErrorNotice extends StatelessWidget {
  const GoalsErrorNotice({
    super.key,
    required this.planningError,
    this.quantityError = false,
    this.onRetry,
    required this.onDismiss,
  });

  final bool planningError;
  final bool quantityError;
  final VoidCallback? onRetry;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final accent = PlanningStyle.accent(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 4, 4),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: .07),
        border: Border.fromBorderSide(PlanningStyle.border(context)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                quantityError
                    ? context.l10n.quantityPlanInfeasible
                    : planningError
                    ? context.l10n.planInfeasible
                    : context.l10n.goalsOperationError,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  height: 1.5,
                ),
              ),
            ),
          ),
          if (onRetry != null)
            IconButton(
              tooltip: context.l10n.retry,
              onPressed: onRetry,
              icon: Icon(Icons.refresh_rounded, color: accent),
            ),
          IconButton(
            tooltip: context.l10n.dismissNotice,
            onPressed: onDismiss,
            icon: Icon(Icons.close_rounded, color: accent),
          ),
        ],
      ),
    );
  }
}
