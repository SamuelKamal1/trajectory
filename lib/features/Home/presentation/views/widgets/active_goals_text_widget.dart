import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:go_router/go_router.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/app_router.dart';
import 'package:trajectory/core/utils/styles.dart';

class ActiveGoalsText extends StatelessWidget {
  const ActiveGoalsText({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Flexible(
          child: Text(
            context.l10n.activeGoals,
            style: Styles.textStyle18(context),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        TextButton(
          onPressed: () {
            context.go(AppRouter.kGoals);
          },
          style: TextButton.styleFrom(
            foregroundColor: primaryColor,
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          child: Text(
            context.l10n.seeAll,
            style: Styles.textStyle16(context).copyWith(color: primaryColor),
          ),
        ),
      ],
    );
  }
}
