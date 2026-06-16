import 'package:flutter/material.dart';

class DailyActionsBody extends StatelessWidget {
  const DailyActionsBody({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'Daily Actions',
        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
      )
    );
  }
}