import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:trajectory/core/utils/date_format.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/date_info_widget.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';

class DateSectionWidget extends StatelessWidget {
  const DateSectionWidget({super.key, required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: DateInfoWidget(
              dateType: context.l10n.startDate,
              dateValue: _formatDate(context, goal.startDate),
            ),
          ),
          VerticalDivider(width: 10, thickness: 1, color: Colors.grey[400]),
          Expanded(
            child: DateInfoWidget(
              dateType: goal.type == GoalType.quantitative
                  ? context.l10n.deadline
                  : context.l10n.endDate,
              dateValue: _formatDate(
                context,
                goal.type == GoalType.quantitative
                    ? goal.deadline
                    : goal.endDate,
                ongoing: goal.type == GoalType.recurring,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(
    BuildContext context,
    DateTime? date, {
    bool ongoing = false,
  }) {
    if (date == null) {
      return ongoing ? context.l10n.ongoing : context.l10n.notSet;
    }
    return formatShortDate(
      date,
      locale: Localizations.localeOf(context).languageCode,
    );
  }
}
