import 'package:material_ui/material_ui.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';

class DateInfoWidget extends StatelessWidget {
  const DateInfoWidget({
    super.key,
    required this.dateType,
    required this.dateValue,
  });

  final String dateType;
  final String dateValue;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(Icons.calendar_month_rounded, size: 30, color: primaryColor),
        SizedBox(width: 10),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                dateType,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Styles.textStyle12(
                  context,
                ).copyWith(color: Theme.of(context).colorScheme.onSurface),
              ),
              Text(
                dateValue,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Styles.textStyle14(
                  context,
                ).copyWith(color: primaryColor),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
