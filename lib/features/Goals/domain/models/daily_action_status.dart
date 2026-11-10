enum DailyActionStatus {
  planned('planned'),
  completed('completed'),
  skipped('skipped'),
  missed('missed');

  const DailyActionStatus(this.value);

  final String value;
}
