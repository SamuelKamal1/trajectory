enum GoalStatus {
  active('active'),
  completed('completed');

  const GoalStatus(this.value);

  final String value;

  String get label => '${value[0].toUpperCase()}${value.substring(1)}';

  static GoalStatus fromValue(String value) {
    final normalizedValue = value.trim().toLowerCase();
    // Legacy rows and backups may still carry the retired 'paused' and
    // 'archived' statuses. They load as active; the load-time
    // normalization in GoalCubit immediately recompletes goals whose
    // work is actually done, so a finished goal ends up completed and
    // an unfinished one comes back active.
    if (normalizedValue == 'paused' || normalizedValue == 'archived') {
      return GoalStatus.active;
    }
    return GoalStatus.values.firstWhere(
      (status) => status.value == normalizedValue,
      orElse: () => throw ArgumentError('Unknown goal status: $value'),
    );
  }
}
