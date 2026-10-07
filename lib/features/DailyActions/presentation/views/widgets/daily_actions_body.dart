import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/features/DailyActions/presentation/views/widgets/daily_actions_banner.dart';
import 'package:trajectory/features/DailyActions/presentation/views/widgets/daily_actions_header.dart';
import 'package:trajectory/features/DailyActions/presentation/views/widgets/daily_actions_list.dart';
import 'package:trajectory/features/DailyActions/presentation/views/widgets/daily_actions_list_tile.dart';

class DailyActionsBody extends StatelessWidget {
  const DailyActionsBody({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DailyActionsHeader(),
            const SizedBox(height: 20),
            DailyActionsBanner(),
            const SizedBox(height: 20),
            Text("Recommended for You", style: Styles.textStyle14),
            const SizedBox(height: 10),
            DailyActionsList(),
          ],
        ),
      ),
    );
  }
}

