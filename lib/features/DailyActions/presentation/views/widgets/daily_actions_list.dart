import 'package:flutter/material.dart';
import 'package:trajectory/features/DailyActions/presentation/views/widgets/daily_actions_list_tile.dart';

class DailyActionsList extends StatelessWidget {
  const DailyActionsList({super.key});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: ListView.builder(
        itemCount: 5,
        itemBuilder: (context, index) {
          return const DailyActionsListTile();
        },
      ),
    );
  }
}
