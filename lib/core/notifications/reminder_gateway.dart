/// Low-level gateway to the OS notification scheduler.
///
/// Abstracted so reminder logic can be tested without platform plugins.
abstract class ReminderGateway {
  Future<void> initialize();
  Future<bool> requestPermissions();
  Future<void> scheduleDailyReminder({
    required int id,
    required int hour,
    required int minute,
    required String title,
    required String body,
  });
  Future<void> cancelAll();
}
