import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_form_state.dart';

class GoalFormCubit extends Cubit<GoalFormState> {
  GoalFormCubit({GoalType initialType = GoalType.quantitative})
    : super(GoalFormState(type: initialType)) {
    currentValueController.text = '0';
  }

  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final categoryController = TextEditingController();
  final targetValueController = TextEditingController();
  final currentValueController = TextEditingController();
  final unitController = TextEditingController();
  final frequencyController = TextEditingController();
  final durationMinutesController = TextEditingController();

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

  void setPeriod(GoalPeriod? period) {
    emit(
      period == null
          ? state.copyWith(clearPeriod: true)
          : state.copyWith(period: period),
    );
  }

  void setStartDate(DateTime date) {
    emit(
      state.copyWith(
        startDate: date,
        clearDeadline: state.deadline?.isBefore(date) ?? false,
        clearEndDate: state.endDate?.isBefore(date) ?? false,
      ),
    );
  }

  void setDeadline(DateTime? date) {
    emit(
      date == null
          ? state.copyWith(clearDeadline: true)
          : state.copyWith(deadline: date),
    );
  }

  void setEndDate(DateTime? date) {
    emit(
      date == null
          ? state.copyWith(clearEndDate: true)
          : state.copyWith(endDate: date),
    );
  }

  Goal createGoal() {
    final start = state.startDate;
    if (start == null) {
      throw StateError('A start date is required');
    }

    return Goal(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: titleController.text.trim(),
      description: _optionalText(descriptionController),
      type: state.type,
      category: _optionalText(categoryController),
      startDate: start,
      deadline: state.deadline,
      endDate: state.endDate,
      targetValue: _optionalNumber(targetValueController),
      currentValue: _numberOrZero(currentValueController),
      unit: _optionalText(unitController),
      frequency: _optionalInteger(frequencyController),
      period: state.period,
      durationMinutes: _optionalInteger(durationMinutesController),
    );
  }

  @override
  Future<void> close() {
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
}
