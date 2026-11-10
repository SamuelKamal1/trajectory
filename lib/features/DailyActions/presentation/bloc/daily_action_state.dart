import 'package:trajectory/features/Goals/domain/domain.dart';

enum DailyActionStatusState { initial, loading, loaded, failure }

class DailyActionState {
  const DailyActionState({
    this.status = DailyActionStatusState.initial,
    this.actions = const [],
    this.errorMessage,
    this.startDate,
    this.endDate,
  });

  final DailyActionStatusState status;
  final List<DailyAction> actions;
  final String? errorMessage;
  final DateTime? startDate;
  final DateTime? endDate;

  bool get isLoading => status == DailyActionStatusState.loading;
  int get completedCount => actions
      .where((action) => action.status == DailyActionStatus.completed)
      .length;

  DailyActionState copyWith({
    DailyActionStatusState? status,
    List<DailyAction>? actions,
    String? errorMessage,
    DateTime? startDate,
    DateTime? endDate,
    bool clearError = false,
  }) {
    return DailyActionState(
      status: status ?? this.status,
      actions: actions ?? this.actions,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
    );
  }
}
