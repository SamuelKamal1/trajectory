import 'package:flutter/material.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/date_info_widget.dart';

class DateSectionWidget extends StatelessWidget {
  const DateSectionWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          DateInfoWidget(dateType: 'Start Date', dateValue: 'Jan 1, 2024'),
          VerticalDivider(width: 10, thickness: 1, color: Colors.grey[400]),
          DateInfoWidget(dateType: 'End Date', dateValue: 'Dec 31, 2024'),
        ],
      ),
    );
  }
}
