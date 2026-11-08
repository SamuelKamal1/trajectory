import 'package:flutter/material.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';

class GoalFormViewModel extends ChangeNotifier {
  GoalFormViewModel({GoalType initialType = GoalType.quantitative})
    : selectedType = initialType;

  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final categoryController = TextEditingController();
  final targetValueController = TextEditingController();
  final currentValueController = TextEditingController(text: '0');
  final unitController = TextEditingController();
  final frequencyController = TextEditingController();
  final durationMinutesController = TextEditingController();

  GoalType selectedType;
  GoalPeriod? selectedPeriod;
  DateTime? startDate;
  DateTime? deadline;
  DateTime? endDate;

  void setType(GoalType type) {
    if (selectedType == type) {
      return;
    }
    selectedType = type;
    notifyListeners();
  }

  void setPeriod(GoalPeriod? period) {
    selectedPeriod = period;
    notifyListeners();
  }

  void setStartDate(DateTime date) {
    startDate = date;
    if (deadline != null && deadline!.isBefore(date)) {
      deadline = null;
    }
    if (endDate != null && endDate!.isBefore(date)) {
      endDate = null;
    }
    notifyListeners();
  }

  void setDeadline(DateTime? date) {
    deadline = date;
    notifyListeners();
  }

  void setEndDate(DateTime? date) {
    endDate = date;
    notifyListeners();
  }

  Goal createGoal() {
    final start = startDate;
    if (start == null) {
      throw StateError('A start date is required');
    }

    return Goal(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: titleController.text.trim(),
      description: _optionalText(descriptionController),
      type: selectedType,
      category: _optionalText(categoryController),
      startDate: start,
      deadline: deadline,
      endDate: endDate,
      targetValue: _optionalNumber(targetValueController),
      currentValue: _numberOrZero(currentValueController),
      unit: _optionalText(unitController),
      frequency: _optionalInteger(frequencyController),
      period: selectedPeriod,
      durationMinutes: _optionalInteger(durationMinutesController),
    );
  }

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    categoryController.dispose();
    targetValueController.dispose();
    currentValueController.dispose();
    unitController.dispose();
    frequencyController.dispose();
    durationMinutesController.dispose();
    super.dispose();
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
