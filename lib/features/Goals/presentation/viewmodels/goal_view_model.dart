import 'package:flutter/foundation.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';

class GoalViewModel extends ChangeNotifier {
  GoalViewModel({GoalRepository? repository})
    : _repository = repository ?? SharedPreferencesGoalRepository();

  final GoalRepository _repository;
  List<Goal> _goals = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<Goal> get goals => List.unmodifiable(_goals);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadGoals() async {
    await _run(() async {
      _goals = await _repository.getGoals();
    });
  }

  Future<bool> addGoal(Goal goal) async {
    return _run(() async {
      await _repository.saveGoal(goal);
      _goals = await _repository.getGoals();
    });
  }

  Future<bool> deleteGoal(String id) async {
    return _run(() async {
      await _repository.deleteGoal(id);
      _goals = _goals.where((goal) => goal.id != id).toList();
    });
  }

  Future<bool> _run(Future<void> Function() operation) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await operation();
      return true;
    } catch (error) {
      _errorMessage = 'Unable to update goals: $error';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
