import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';

abstract interface class GoalRepository {
  Future<List<Goal>> getGoals();
  Future<void> saveGoal(Goal goal);
  Future<void> deleteGoal(String id);
}

class SharedPreferencesGoalRepository implements GoalRepository {
  SharedPreferencesGoalRepository({SharedPreferences? preferences})
    : _preferences = preferences;

  static const _storageKey = 'goals';
  SharedPreferences? _preferences;

  Future<SharedPreferences> get _store async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  @override
  Future<List<Goal>> getGoals() async {
    final store = await _store;
    final values = store.getStringList(_storageKey) ?? [];
    return values
        .map(
          (value) =>
              Goal.fromMap(Map<String, Object?>.from(jsonDecode(value) as Map)),
        )
        .toList();
  }

  @override
  Future<void> saveGoal(Goal goal) async {
    final goals = await getGoals();
    final index = goals.indexWhere((item) => item.id == goal.id);
    if (index == -1) {
      goals.add(goal);
    } else {
      goals[index] = goal;
    }
    await _write(goals);
  }

  @override
  Future<void> deleteGoal(String id) async {
    final goals = await getGoals();
    goals.removeWhere((goal) => goal.id == id);
    await _write(goals);
  }

  Future<void> _write(List<Goal> goals) async {
    final store = await _store;
    await store.setStringList(
      _storageKey,
      goals.map((goal) => jsonEncode(goal.toMap())).toList(),
    );
  }
}
