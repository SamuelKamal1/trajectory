import 'package:flutter/material.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_details_body.dart';

class GoalsDetailsView extends StatelessWidget {
  const GoalsDetailsView({super.key, this.goal});

  final Goal? goal;

  @override
  Widget build(BuildContext context) {
    return GoalsDetailsBody(goal: goal);
  }
}
