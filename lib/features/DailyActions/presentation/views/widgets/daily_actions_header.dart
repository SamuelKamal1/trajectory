import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';

class DailyActionsHeader extends StatelessWidget {
  const DailyActionsHeader({super.key});

  String _currentDate(BuildContext context) {
    final now = DateTime.now();
    final code = Localizations.localeOf(context).languageCode;
    // intl's English month data is not compiled in; only non-English
    // locales go through DateFormat (their symbols are initialized at
    // startup).
    if (code == 'en') {
      const months = [
        'January',
        'February',
        'March',
        'April',
        'May',
        'June',
        'July',
        'August',
        'September',
        'October',
        'November',
        'December',
      ];
      return '${months[now.month - 1]} ${now.day}';
    }
    return DateFormat('MMMM d', code).format(now);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.navDailyActions,
          style: Styles.textStyle26(
            context,
          ).copyWith(color: Theme.of(context).colorScheme.onSurface),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final date = _currentDate(context);

            if (constraints.maxWidth < 160) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.todayPrefix,
                    style: Styles.textStyle18(context),
                  ),
                  Text(
                    date,
                    style: Styles.textStyle18(
                      context,
                    ).copyWith(color: primaryColor),
                  ),
                ],
              );
            }

            return Wrap(
              spacing: 4,
              children: [
                Text(
                  context.l10n.todayPrefix,
                  style: Styles.textStyle18(context),
                ),
                Text(
                  date,
                  style: Styles.textStyle18(
                    context,
                  ).copyWith(color: primaryColor),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
