import 'package:trajectory/core/widgets/planning_notice.dart';
import 'package:trajectory/core/widgets/app_snakbars.dart';
import 'package:trajectory/core/widgets/planning_style.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:trajectory/core/utils/number_format.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/Goals/domain/services/workload_service.dart';

class WorkloadPanel extends StatefulWidget {
  const WorkloadPanel({super.key});
  @override
  State<WorkloadPanel> createState() => _WorkloadPanelState();
}

class _WorkloadPanelState extends State<WorkloadPanel> {
  double? budget;
  bool _postponing = false;

  Future<void> _postponeLowPriority() async {
    setState(() => _postponing = true);
    final moved = await context
        .read<DailyActionCubit>()
        .postponeLowPriorityForToday();
    if (!mounted) return;
    setState(() => _postponing = false);
    if (moved.isEmpty) {
      AppSnakbars.showInfo(context, message: context.l10n.postponeNone);
    } else {
      final separator =
          Localizations.localeOf(context).languageCode == 'ar' ? '، ' : ', ';
      AppSnakbars.showSuccess(
        context,
        message: context.l10n.postponeDone(moved.join(separator)),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = await GoalDatabase().database;
    final rows = await db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: ['daily_minutes'],
    );
    if (mounted) {
      setState(
        () => budget = rows.isEmpty
            ? null
            : double.tryParse(rows.single['value'] as String),
      );
    }
  }

  Future<void> _edit() async {
    final selected = await showDialog<String>(
      context: context,
      builder: (_) => _BudgetDialog(
        initial: budget == null ? '' : formatQuantity(budget!),
      ),
    );
    if (selected == null) return;
    final db = await GoalDatabase().database;
    // 0 means "no limit", the same as an empty field, never a 0-minute
    // budget (that would push every lesson out of its day).
    final minutes = int.tryParse(selected);
    final noLimit = selected.isEmpty || minutes == 0;
    if (noLimit) {
      await db.delete(
        'app_settings',
        where: 'key = ?',
        whereArgs: ['daily_minutes'],
      );
    } else {
      await db.rawInsert(
        'INSERT OR REPLACE INTO app_settings(key,value) VALUES(?,?)',
        ['daily_minutes', selected],
      );
    }
    if (mounted) setState(() => budget = noLimit ? null : minutes?.toDouble());
    if (!mounted) return;
    // The budget is a scheduling input: rebalance and refresh Today right
    // away, not only on the next manual refresh.
    await context.read<DailyActionCubit>().applySchedulingSettings();
  }

  @override
  Widget build(BuildContext context) {
    final goals = context.watch<GoalCubit>().state.goals;
    final actionState = context.watch<DailyActionCubit>().state;
    final actions = actionState.actions;
    final workload = workloadForDay(goals, actions, DateTime.now());
    final names = goals
        .where((g) => workload.unknownGoalIds.contains(g.id))
        .map((g) => g.title)
        .join(
          Localizations.localeOf(context).languageCode == 'ar' ? '، ' : ', ',
        );
    final movedMinutes = movedOffMinutesForDay(goals, actions, DateTime.now());
    final scheme = Theme.of(context).colorScheme;
    final accent = PlanningStyle.accent(context);
    final known =
        '${workload.knownMinutes > 0 && workload.knownMinutes.round() == 0 ? context.l10n.lessThanOne : formatQuantity(workload.knownMinutes)} ${context.l10n.minutesLabel}';
    Widget metric(IconData icon, String label, String value) => Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: .07),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  value,
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    Widget note(String text, IconData icon, {bool warning = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 18,
            color: warning ? scheme.error : scheme.onSurfaceVariant,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: warning ? scheme.error : scheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.fromBorderSide(PlanningStyle.border(context)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        iconColor: accent,
        collapsedIconColor: scheme.onSurfaceVariant,
        leading: Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: .1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(Icons.schedule_rounded, color: accent, size: 22),
        ),
        title: Text(
          context.l10n.workloadTitle,
          style: TextStyle(
            color: scheme.onSurface,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        children: [
          metric(Icons.timelapse_rounded, context.l10n.knownTime, known),
          if (movedMinutes > 0)
            metric(
              Icons.next_plan_outlined,
              context.l10n.movedToLaterTime,
              '${formatQuantity(movedMinutes)} ${context.l10n.minutesLabel}',
            ),
          metric(
            Icons.event_available_outlined,
            context.l10n.dailyTimeBudget,
            budget == null
                ? context.l10n.budgetUnset
                : '${formatQuantity(budget!)} ${context.l10n.minutesLabel}',
          ),
          if (workload.exceeds(budget)) ...[
            PlanningNotice(message: context.l10n.budgetConflict),
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: accent,
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: _postponing ? null : _postponeLowPriority,
                icon: const Icon(Icons.next_plan_outlined, size: 18),
                label: Text(
                  _postponing
                      ? context.l10n.postponeWorking
                      : context.l10n.postponeLowPriority,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
          if (names.isNotEmpty)
            note(
              '${context.l10n.unestimatedGoals}: $names',
              Icons.help_outline_rounded,
            ),
          if (actionState.unfixableGoalIds.isNotEmpty)
            PlanningNotice(message: context.l10n.planInfeasible),
          if (actionState.scheduleConflicts.isNotEmpty)
            PlanningNotice(
              message: actionState.scheduleConflicts
                  .map(
                    (conflict) => conflict.competingGoalTitles.isEmpty
                        ? context.l10n.scheduleConflictNoCompetitors(
                            conflict.goalTitle,
                            formatQuantity(conflict.missingMinutes),
                          )
                        : context.l10n.scheduleConflict(
                            conflict.goalTitle,
                            formatQuantity(conflict.missingMinutes),
                            conflict.competingGoalTitles.join(
                              Localizations.localeOf(context).languageCode ==
                                      'ar'
                                  ? '، '
                                  : ', ',
                            ),
                          ),
                  )
                  .join('\n'),
            ),
          note(context.l10n.workloadHelp, Icons.info_outline_rounded),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: PlanningStyle.button(context),
              onPressed: _edit,
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: Text(
                context.l10n.editTimeBudget,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Budget input dialog. It owns its text controller so the controller is
/// disposed only when the route's closing animation has fully unmounted
/// the field; disposing it in the caller while the exit animation still
/// shows the field throws "TextEditingController used after dispose" and
/// cascades into a full-screen framework assertion (see
/// budget_dialog_render_test.dart).
class _BudgetDialog extends StatefulWidget {
  const _BudgetDialog({required this.initial});

  final String initial;

  @override
  State<_BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<_BudgetDialog> {
  late final TextEditingController _controller;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Theme.of(context).colorScheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: PlanningStyle.shape(context),
      title: Text(context.l10n.dailyTimeBudget),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          keyboardType: TextInputType.number,
          decoration: PlanningStyle.input(
            context,
            context.l10n.minutesBudgetHelp,
          ),
          validator: (v) {
            if (v == null || v.trim().isEmpty) return null;
            final n = int.tryParse(v);
            return n == null || n < 0 ? context.l10n.wholeNumberError : null;
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          style: PlanningStyle.button(context),
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.pop(context, _controller.text.trim());
            }
          },
          child: Text(context.l10n.saveChanges),
        ),
      ],
    );
  }
}
