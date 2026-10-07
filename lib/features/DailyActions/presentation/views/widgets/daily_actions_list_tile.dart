import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';

class DailyActionsListTile extends StatelessWidget {
  const DailyActionsListTile({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      margin: const EdgeInsets.only(bottom: 15),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: primaryColor.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Icon(
            Icons.directions_run,
            color: Color.fromARGB(255, 0, 153, 143),
          ),
        ),
        title: Text(
          "Run 5km in the morning",
          style: Styles.textStyle14.copyWith(
            color: primaryColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          "Run a Marathon",
          style: Styles.textStyle12.copyWith(color: Colors.grey[600]),
        ),
        horizontalTitleGap: 30,
        trailing: Checkbox(
          value: false,
          onChanged: (value) {},
          shape: const CircleBorder(),
          activeColor: primaryColor,
          side: BorderSide(color: Colors.grey.withValues(alpha: 0.5)),
        ),
      ),
    );
  }
}
