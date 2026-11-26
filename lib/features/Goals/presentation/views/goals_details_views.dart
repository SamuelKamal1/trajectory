import 'package:material_ui/material_ui.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_details_body.dart';

class GoalsDetailsView extends StatelessWidget {
  const GoalsDetailsView({super.key, this.goalId});

  final String? goalId;

  @override
  Widget build(BuildContext context) {
    return GoalsDetailsBody(goalId: goalId);
  }
}
