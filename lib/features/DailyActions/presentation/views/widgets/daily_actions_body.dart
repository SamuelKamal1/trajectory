import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/core/widgets/app_banner.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_state.dart';
import 'package:trajectory/features/DailyActions/presentation/views/widgets/daily_actions_header.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';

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
            AppBanner(
              icon: Icons.star_rounded,
              title: 'Daily Focus',
              description:
                  'Focus on the next right action that moves you forward.',
            ),
            const SizedBox(height: 20),
            Text("Recommended for You", style: Styles.textStyle14),
            const SizedBox(height: 10),
            Expanded(
              child: BlocBuilder<DailyActionCubit, DailyActionState>(
                builder: (context, state) {
                  if (state.isLoading && state.actions.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (state.status == DailyActionStatusState.failure &&
                      state.actions.isEmpty) {
                    return Center(
                      child: Text(
                        state.errorMessage ?? 'Unable to load daily actions.',
                      ),
                    );
                  }
                  if (state.actions.isEmpty) {
                    return const Center(
                      child: Text('No actions planned for today.'),
                    );
                  }
                  return ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: state.actions.length,
                    itemBuilder: (context, index) {
                      return _DailyActionTile(action: state.actions[index]);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DailyActionTile extends StatelessWidget {
  const _DailyActionTile({required this.action});

  final DailyAction action;

  @override
  Widget build(BuildContext context) {
    final isCompleted = action.status == DailyActionStatus.completed;
    final isSkipped = action.status == DailyActionStatus.skipped;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
      ),
      margin: const EdgeInsets.only(bottom: 15),
      child: ListTile(
        leading: Icon(
          isSkipped ? Icons.remove_circle_outline : Icons.task_alt,
          color: isSkipped ? Colors.grey : primaryColor,
        ),
        title: Text(
          '${action.plannedValue} ${action.unit}',
          style: Styles.textStyle14.copyWith(fontWeight: FontWeight.bold),
        ),
        subtitle: Text('Goal: ${action.goalId}'),
        trailing: Checkbox(
          value: isCompleted,
          onChanged: isSkipped
              ? null
              : (_) {
                  final cubit = context.read<DailyActionCubit>();
                  if (isCompleted) {
                    cubit.undoAction(action.id);
                  } else {
                    cubit.completeAction(action.id);
                  }
                },
          shape: const CircleBorder(),
          activeColor: primaryColor,
        ),
      ),
    );
  }
}
