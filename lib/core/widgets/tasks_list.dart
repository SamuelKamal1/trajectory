import 'package:flutter/material.dart';
import 'package:trajectory/core/widgets/tasks_tile.dart';

class TasksList extends StatelessWidget {
  const TasksList({super.key, required this.physics, required this.itemCount});

  final ScrollPhysics physics;
  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      shrinkWrap: true,
      physics: physics,
      itemCount: itemCount,
      itemBuilder: (context, index) {
        return const TasksTile();
      },
    );
  }
}
