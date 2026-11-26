import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_form_cubit.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/add_goal_text_field.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/budget_fit_notice.dart';

class PlanningOptions extends StatefulWidget {
  const PlanningOptions({
    super.key,
    required this.model,
    this.quantitative = true,
  });
  final GoalFormCubit model;
  final bool quantitative;
  @override
  State<PlanningOptions> createState() => _PlanningOptionsState();
}

class _PlanningOptionsState extends State<PlanningOptions> {
  Widget _help(BuildContext context, IconData icon, String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(text)),
          ],
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final model = widget.model;
    final labels = [
      context.l10n.mon,
      context.l10n.tue,
      context.l10n.wed,
      context.l10n.thu,
      context.l10n.fri,
      context.l10n.sat,
      context.l10n.sun,
    ];
    return ExpansionTile(
      shape: const Border(),
      collapsedShape: const Border(),
      title: Text(context.l10n.planningOptions),
      childrenPadding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
      children: [
        _help(
          context,
          Icons.calendar_month_outlined,
          context.l10n.planningOptionsHelp,
        ),
        Wrap(
          spacing: 6,
          children: [
            for (var i = 0; i < 7; i++)
              FilterChip(
                label: Text(labels[i]),
                selected: model.availableWeekdays.contains(i + 1),
                onSelected: (v) => setState(() {
                  v
                      ? model.availableWeekdays.add(i + 1)
                      : model.availableWeekdays.remove(i + 1);
                }),
              ),
          ],
        ),
        if (widget.quantitative)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(context.l10n.dailyCap),
          ),
        if (widget.quantitative)
          AddGoalTextField(
            readable: true,
            label: context.l10n.dailyCapShort,
            hintText: context.l10n.dailyCapHint,
            controller: model.dailyCapController,
            keyboardType: TextInputType.number,
            isRequired: false,
            validator: (v) {
              if (v == null || v.trim().isEmpty) return null;
              final n = double.tryParse(v);
              return n == null || !n.isFinite || n < 0
                  ? context.l10n.mustBePositive(context.l10n.dailyCap)
                  : null;
            },
          ),
        _help(context, Icons.timer_outlined, context.l10n.estimateHelp),
        AddGoalTextField(
          readable: true,
          label: context.l10n.minutesPerUnit,
          hintText: context.l10n.estimateHint,
          controller: model.minutesPerUnitController,
          keyboardType: TextInputType.number,
          isRequired: false,
          validator: (v) {
            if (v == null || v.trim().isEmpty) return null;
            final n = double.tryParse(v);
            return n == null || !n.isFinite || n <= 0
                ? context.l10n.mustBePositive(context.l10n.minutesPerUnit)
                : null;
          },
        ),
        AddGoalTextField(
          readable: true,
          label: context.l10n.manualPriority,
          hintText: context.l10n.priorityHint,
          controller: model.priorityController,
          keyboardType: TextInputType.number,
          isRequired: false,
          validator: (v) =>
              v == null || v.trim().isEmpty || int.tryParse(v) != null
              ? null
              : context.l10n.wholeNumberError,
        ),
        if (widget.quantitative)
          BudgetFitNotice(model: model),
        _help(context, Icons.info_outline, context.l10n.capacityScope),
        const SizedBox(height: 16),
      ],
    );
  }
}
