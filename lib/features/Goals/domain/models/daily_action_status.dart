enum DailyActionStatus {
  planned('planned'),
  completed('completed'),
  skipped('skipped'),
  missed('missed'),
  rescheduled('rescheduled');

  const DailyActionStatus(this.value);

  final String value;
}
