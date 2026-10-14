import 'package:flutter/material.dart';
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
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              dateType,
              style: Styles.textStyle12.copyWith(color: Colors.black54),
            ),
            Text(
              dateValue,
              style: Styles.textStyle14.copyWith(color: primaryColor),
            ),
          ],
        ),
      ],
    );
  }
}
