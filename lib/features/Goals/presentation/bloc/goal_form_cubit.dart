import 'package:trajectory/features/Goals/domain/domain.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/utils/number_format.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_form_state.dart';

class GoalFormCubit extends Cubit<GoalFormState> {
  GoalFormCubit({
    GoalType initialType = GoalType.quantitative,
    this.initialGoal,
  }) : super(
         GoalFormState(
           type: initialGoal?.type ?? initialType,
           period: initialGoal?.period,
           startDate: initialGoal?.startDate,
           deadline: initialGoal?.deadline,
           endDate: initialGoal?.endDate,
           splitUnits: initialGoal?.splitUnits ?? false,
         ),
       ) {
    final goal = initialGoal;
    availableWeekdays = [...?goal?.availableWeekdays];
    minutesPerUnitController.text = goal?.minutesPerUnit == null
        ? ''
        : formatQuantity(goal!.minutesPerUnit!);
    priorityController.text = (goal?.priority ?? 0).toString();
    dailyCapController.text = goal?.dailyCap == null
        ? ''
        : formatQuantity(goal!.dailyCap!);
    titleController.text = goal?.title ?? '';
    descriptionController.text = goal?.description ?? '';
    categoryController.text = goal?.category ?? '';
    targetValueController.text = goal?.targetValue == null
        ? ''
        : formatQuantity(goal!.targetValue!);
    currentValueController.text = formatQuantity(goal?.currentValue ?? 0);
    unitController.text = goal?.unit ?? '';
    frequencyController.text = goal?.frequency?.toString() ?? '';
    durationMinutesController.text = goal?.durationMinutes?.toString() ?? '';
  }

  List<int> availableWeekdays = [];
  final minutesPerUnitController = TextEditingController();
  final priorityController = TextEditingController();
  final dailyCapController = TextEditingController();
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final categoryController = TextEditingController();
  final targetValueController = TextEditingController();
  final currentValueController = TextEditingController();
  final unitController = TextEditingController();
  final frequencyController = TextEditingController();
  final durationMinutesController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  GoalType get selectedType => state.type;
  GoalPeriod? get selectedPeriod => state.period;
  DateTime? get startDate => state.startDate;
  DateTime? get deadline => state.deadline;
  DateTime? get endDate => state.endDate;

  void setType(GoalType type) {
    if (state.type != type) {
      emit(state.copyWith(type: type));
    }
  }

  void setSplitUnits(bool value) {
    if (state.splitUnits != value) emit(state.copyWith(splitUnits: value));
  }

  void setPeriod(GoalPeriod? period) {
    emit(
      period == null
          ? state.copyWith(clearPeriod: true)
          : state.copyWith(period: period),
    );
  }

  void setStartDate(DateTime date) {
    final normalizedDate = _calendarDate(date);
    emit(
      state.copyWith(
        startDate: normalizedDate,
        clearDeadline: state.deadline?.isBefore(normalizedDate) ?? false,
        clearEndDate: state.endDate?.isBefore(normalizedDate) ?? false,
      ),
    );
  }

  void setDeadline(DateTime? date) {
    emit(
      date == null
          ? state.copyWith(clearDeadline: true)
          : state.copyWith(deadline: _calendarDate(date)),
    );
  }

  void setEndDate(DateTime? date) {
    emit(
      date == null
          ? state.copyWith(clearEndDate: true)
          : state.copyWith(endDate: _calendarDate(date)),
    );
  }

  /// Switches a habit between running indefinitely and stopping on a date.
  /// Ongoing clears the end date; a dated habit starts from a month ahead so
  /// the date field never opens empty.
  void setHabitOngoing(bool ongoing) {
    if (ongoing) {
      setEndDate(null);
      return;
    }
    final base = state.startDate ?? _calendarDate(DateTime.now());
    setEndDate(base.add(const Duration(days: 30)));
  }

  Goal createGoal() {
    final start = state.startDate;
    if (start == null) {
      throw StateError('A start date is required');
    }

    return Goal(
      id: initialGoal?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: titleController.text.trim(),
      description: _optionalText(descriptionController),
      type: state.type,
      category: _optionalText(categoryController),
      startDate: start,
      deadline: state.type == GoalType.quantitative ? state.deadline : null,
      endDate: state.type == GoalType.recurring ? state.endDate : null,
      targetValue:
          initialGoal?.targetValue != null &&
              targetValueController.text ==
                  formatQuantity(initialGoal!.targetValue!)
          ? initialGoal!.targetValue
          : _optionalNumber(targetValueController),
      currentValue:
          initialGoal != null &&
              currentValueController.text ==
                  formatQuantity(initialGoal!.currentValue)
          ? initialGoal!.currentValue
          : _numberOrZero(currentValueController),
      unit: state.type == GoalType.quantitative
          ? _optionalText(unitController)
          : null,
      frequency: _optionalInteger(frequencyController),
      period: state.period,
      durationMinutes: _optionalInteger(durationMinutesController),
      availableWeekdays: List.unmodifiable(availableWeekdays),
      minutesPerUnit:
          initialGoal?.minutesPerUnit != null &&
              minutesPerUnitController.text ==
                  formatQuantity(initialGoal!.minutesPerUnit!)
          ? initialGoal!.minutesPerUnit
          : _optionalNumber(minutesPerUnitController),
      splitUnits: state.type == GoalType.quantitative && state.splitUnits,
      priority: _optionalInteger(priorityController) ?? 0,
      dailyCap: _dailyCapValue(),
      status: initialGoal?.status ?? GoalStatus.active,
      createdAt: initialGoal?.createdAt,
    );
  }

  /// Blank or zero means no daily limit.
  double? _dailyCapValue() {
    final initial = initialGoal?.dailyCap;
    if (initial != null &&
        dailyCapController.text == formatQuantity(initial)) {
      return initial;
    }
    final parsed = _optionalNumber(dailyCapController);
    if (parsed != null && parsed <= 0) return null;
    return parsed;
  }

  void validatePlan(Goal goal) {
    final service = GoalPlanningService();
    if (goal.type == GoalType.quantitative &&
        goal.currentValue < goal.targetValue!) {
      final now = DateTime.now();
      final today = DateTime.utc(now.year, now.month, now.day);
      final start = goal.startDate.isAfter(today) ? goal.startDate : today;
      if ((goal.deadline ?? goal.endDate)!.isBefore(start)) {
        throw StateError('planInfeasible');
      }
      service.plan(
        GoalPlanningInput(
          goalId: goal.id,
          startDate: start,
          endDate: (goal.deadline ?? goal.endDate)!,
          targetAmount: goal.targetValue!,
          currentAmount: goal.currentValue,
          unit: goal.unit!,
          availableWeekdays: goal.availableWeekdays,
          dailyCap: goal.dailyCap,
        ),
      );
    } else if (goal.type == GoalType.recurring) {
      final today = DateTime.now();
      const horizon = RecurringHorizon();
      service.planRecurring(
        goalId: goal.id,
        startDate: goal.endDate == null
            ? horizon.rollingStart(goal, today)
            : goal.startDate,
        endDate: horizon.planningEnd(goal, today),
        frequency: goal.frequency!,
        period: goal.period!,
        durationMinutes: goal.durationMinutes,
        availableWeekdays: goal.availableWeekdays,
      );
    }
  }

  final Goal? initialGoal;

  @override
  Future<void> close() {
    minutesPerUnitController.dispose();
    priorityController.dispose();
    dailyCapController.dispose();
    titleController.dispose();
    descriptionController.dispose();
    categoryController.dispose();
    targetValueController.dispose();
    currentValueController.dispose();
    unitController.dispose();
    frequencyController.dispose();
    durationMinutesController.dispose();
    return super.close();
  }

  String? _optionalText(TextEditingController controller) {
    final value = controller.text.trim();
    return value.isEmpty ? null : value;
  }

  double? _optionalNumber(TextEditingController controller) {
    final value = controller.text.trim();
    return value.isEmpty ? null : double.tryParse(value);
  }

  double _numberOrZero(TextEditingController controller) {
    return double.tryParse(controller.text.trim()) ?? 0;
  }

  int? _optionalInteger(TextEditingController controller) {
    final value = controller.text.trim();
    return value.isEmpty ? null : int.tryParse(value);
  }

  DateTime _calendarDate(DateTime value) {
    return DateTime.utc(value.year, value.month, value.day);
  }
}
