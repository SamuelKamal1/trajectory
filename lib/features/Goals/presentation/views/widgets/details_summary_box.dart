import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/core/widgets/summary_box_widget.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_summary_cards.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';

class DetailsSummaryBox extends StatelessWidget {
  const DetailsSummaryBox({
    super.key,
    required this.goal,
    this.actions = const [],
  });

  final Goal goal;
  final List<DailyAction> actions;

  @override
  Widget build(BuildContext context) {
    return SummaryBox(
      showSpacer: false,
      progress: goal.progress,
      content: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Current Progress',
              style: Styles.textStyle16.copyWith(
                color: secondaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            Row(
              children: [
                Text(
                  _formatNumber(goal.currentValue),
                  style: Styles.textStyle26.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 24,
                  ),
                ),
                Text(' / ', style: Styles.textStyle18),
                Text(
                  goal.targetValue == null
                      ? 'Habit'
                      : _formatNumber(goal.targetValue!),
                  style: Styles.textStyle18,
                ),
                if (goal.type == GoalType.quantitative) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Remaining: ${_formatNumber(_remaining)} ${goal.unit ?? ''}',
                    style: Styles.textStyle14,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Today's planned: ${_formatNumber(_todayPlanned)} ${goal.unit ?? ''}",
                    style: Styles.textStyle12,
                  ),
                  Text(
                    'Required daily pace: ${_formatNumber(_requiredPace)} ${goal.unit ?? ''}',
                    style: Styles.textStyle12,
                  ),
                  Text(
                    'Missed action days: $_missedCount',
                    style: Styles.textStyle12,
                  ),
                  if (_forecastDate != null)
                    Text(
                      'Forecast: ${_formatDate(_forecastDate!)}',
                      style: Styles.textStyle12,
                    ),
                ],
              ],
            ),
          ],
        ),
      ),
      bottomContent: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(
          children: [
            Expanded(
              child: GoalSummaryCards(
                title: goal.type == GoalType.quantitative
                    ? 'Progress'
                    : 'Status',
                value: goal.type == GoalType.quantitative
                    ? '${(goal.progress * 100).round()}%'
                    : (goal.isCompleted ? 'Done' : 'Active'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GoalSummaryCards(
                title: 'Type',
                value: goal.type == GoalType.quantitative
                    ? 'Quantity'
                    : 'Habit',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GoalSummaryCards(
                title: 'Status',
                value: goal.status.label,
              ),
            ),
          ],
        ),
      ),
    );
  }

  double get _remaining =>
      ((goal.targetValue ?? 0) - goal.currentValue).clamp(0, double.infinity);

  double get _todayPlanned {
    final today = DateTime.now();
    return actions
        .where(
          (action) =>
              action.goalId == goal.id &&
              action.actionDate.year == today.year &&
              action.actionDate.month == today.month &&
              action.actionDate.day == today.day,
        )
        .fold(0, (total, action) => total + action.plannedValue);
  }

  int get _missedCount => actions
      .where(
        (action) =>
            action.goalId == goal.id &&
            action.actionDate.isBefore(DateTime.now().toUtc()) &&
            action.status != DailyActionStatus.completed &&
            action.status != DailyActionStatus.skipped,
      )
      .length;

  double get _requiredPace {
    final dueDate = goal.deadline ?? goal.endDate;
    if (dueDate == null || _remaining == 0) {
      return 0;
    }
    final today = DateTime.utc(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );
    final days = dueDate.difference(today).inDays + 1;
    return _remaining / (days > 0 ? days : 1);
  }

  DateTime? get _forecastDate {
    if (_remaining == 0) {
      return null;
    }
    final pace = _requiredPace;
    if (pace <= 0) {
      return null;
    }
    final days = (_remaining / pace).ceil() - 1;
    return DateTime.now().toUtc().add(Duration(days: days));
  }

  String _formatDate(DateTime date) => '${date.year}-${date.month}-${date.day}';

  String _formatNumber(double value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toString();
}
