import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/core/widgets/app_banner.dart';

class GoalDetailsBanner extends StatelessWidget {
  const GoalDetailsBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return AppBanner(
      icon: Icons.menu_book_outlined,
      title: 'Goal Title',
      moreContent: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: primaryColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(5),
        ),
        child: Text(
          'Quantitative Goal',
          style: Styles.textStyle12.copyWith(color: Colors.black54),
        ),
      ),
      description:
          'This is a description of the goal. It provides more details about what the goal entails and how it can be achieved.',
    );
  }
}
