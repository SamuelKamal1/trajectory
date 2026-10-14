import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/features/Home/presentation/views/widgets/active_goals_text_widget.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/active_goals_tile.dart';
import 'package:trajectory/core/widgets/summary_box_widget.dart';
import 'package:trajectory/features/Home/presentation/views/widgets/overall_text_widget.dart';
import 'package:trajectory/features/Home/presentation/views/widgets/welcome_widget.dart';

class HomeBody extends StatelessWidget {
  const HomeBody({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: padding,
        child: Column(
          children: [
            const WelcomeWidget(),
            const SizedBox(height: 20),
            SummaryBox(
              content: OverallText(),
              title: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text('Overall Progress', style: Styles.textStyle14),
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: Column(
                children: [
                  const ActiveGoalsText(),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ListView.builder(
                      itemCount: 5,
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 15),
                          child: const ActiveGoalsTile(),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
