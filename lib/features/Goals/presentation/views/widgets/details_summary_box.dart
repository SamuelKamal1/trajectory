import 'package:trajectory/core/utils/empty_value.dart';
import 'package:trajectory/core/utils/quantity_display.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/core/widgets/summary_box_widget.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_summary_cards.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';

class DetailsSummaryBox extends StatelessWidget {
  const DetailsSummaryBox({super.key, required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    if (goal.needsReview) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          context.l10n.progressNeedsReview,
          style: Styles.textStyle14(context),
        ),
      );
    }
    return SummaryBox(
      showSpacer: false,
      progress: goal.progress,
      progressLabel: goal.showsAdherenceDash ? emptyValueDash : null,
      content: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              goal.type == GoalType.recurring
                  ? context.l10n.adherenceToDate
                  : context.l10n.currentProgress,
              style: Styles.textStyle16(context).copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
            // Numeric ratios must keep their logical order in every
            // locale: in RTL this Row would otherwise render target first
            // ("300 / 120"), silently reversing the meaning.
            if (goal.type == GoalType.recurring)
              Text(
                goal.showsAdherenceDash
                    ? emptyValueDash
                    : '${(goal.progress * 100).round()}%',
                style: Styles.textStyle26(context),
              )
            else
              Directionality(
                textDirection: TextDirection.ltr,
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      quantityDisplay(
                        context,
                        goal.currentValue,
                        goal.unit ?? '',
                      ),
                      style: Styles.textStyle26(
                        context,
                      ).copyWith(fontWeight: FontWeight.bold, fontSize: 24),
                    ),
                    Text(' / ', style: Styles.textStyle18(context)),
                    Text(
                      goal.targetValue == null
                          ? context.l10n.habit
                          : quantityDisplay(
                              context,
                              goal.targetValue!,
                              goal.unit ?? '',
                            ),
                      style: Styles.textStyle18(context),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      bottomContent: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final narrow = constraints.maxWidth < 440;
            final cards = <Widget>[
              GoalSummaryCards(
                title: goal.type == GoalType.quantitative
                    ? context.l10n.progress
                    : context.l10n.adherenceToDate,
                value: goal.showsAdherenceDash
                    ? emptyValueDash
                    : '${(goal.progress * 100).round()}%',
              ),
              const SizedBox(height: 8, width: 10),
              GoalSummaryCards(
                title: context.l10n.type,
                value: goal.type == GoalType.quantitative
                    ? context.l10n.quantity
                    : context.l10n.habit,
              ),
              const SizedBox(height: 8, width: 10),
              GoalSummaryCards(
                title: goal.type == GoalType.quantitative
                    ? context.l10n.status
                    : context.l10n.schedule,
                value: goal.type == GoalType.quantitative
                    ? goalStatusLabel(context, goal.status)
                    : _scheduleLabel(context),
              ),
            ];
            return narrow
                ? Column(children: cards)
                : Row(
                    children: cards
                        .map(
                          (w) => w is GoalSummaryCards ? Expanded(child: w) : w,
                        )
                        .toList(),
                  );
          },
        ),
      ),
    );
  }

  String _scheduleLabel(BuildContext context) {
    final frequency = goal.frequency;
    final period = goal.period;
    if (frequency == null || period == null) {
      return context.l10n.notSet;
    }
    return '$frequency/${periodLabel(context, period.value)}';
  }
}
