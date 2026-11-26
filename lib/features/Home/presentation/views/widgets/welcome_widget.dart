import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/date_format.dart';
import 'package:trajectory/core/utils/styles.dart';

class WelcomeWidget extends StatelessWidget {
  const WelcomeWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  children: [
                    Text(
                      context.l10n.welcome,
                      style: Styles.textStyle26(context),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      context.l10n.welcomeBack,
                      style: Styles.textStyle26(context).copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                context.l10n.welcomeTagline,
                style: Styles.textStyle12(context),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final date = formatHeaderDate(
                DateTime.now(),
                locale: Localizations.localeOf(context).languageCode,
              );
              if (constraints.maxWidth < 160) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.today,
                      style: Styles.textStyle18(context),
                    ),
                    Text(
                      date,
                      style: Styles.textStyle18(
                        context,
                      ).copyWith(color: primaryColor),
                      textAlign: TextAlign.end,
                      softWrap: true,
                    ),
                  ],
                );
              }

              return Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: context.l10n.todayPrefix,
                      style: Styles.textStyle18(context),
                    ),
                    TextSpan(
                      text: date,
                      style: Styles.textStyle18(
                        context,
                      ).copyWith(color: primaryColor),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
              );
            },
          ),
        ),
      ],
    );
  }
}
