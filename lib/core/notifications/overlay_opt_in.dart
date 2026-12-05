import 'goal_reminder_bridge.dart';

/// What Android reports for the "popup over other apps" feature: the stored
/// opt-in, and whether the overlay permission is actually granted.
typedef OverlayStatus = ({bool allowed, bool enabled});

/// One rule for the popup switch on every screen that shows it.
///
/// The switch shows the opt-in only while Android allows the overlay, and a
/// tap asks Android first: the opt-in is kept only when the permission is
/// granted, so the switch never claims a popup that cannot appear.
class OverlayOptIn {
  OverlayOptIn({
    Future<OverlayStatus> Function()? read,
    Future<void> Function(bool)? write,
    Future<void> Function()? openSettings,
  }) : _read = read ?? GoalReminderBridge.overlayStatus,
       _write = write ?? GoalReminderBridge.setOverlay,
       _openSettings =
           openSettings ?? (() => GoalReminderBridge.openSettings('overlay'));

  final Future<OverlayStatus> Function() _read;
  final Future<void> Function(bool) _write;
  final Future<void> Function() _openSettings;

  /// Set while the app is away at the Android screen for a switch tap.
  bool _asked = false;

  /// The value a switch shows: the popup needs both the opt-in and the
  /// permission.
  static bool showsOn(OverlayStatus status) => status.enabled && status.allowed;

  Future<OverlayStatus> read() => _read();

  /// Handles a switch tap and returns the state to display afterwards.
  Future<OverlayStatus> toggle(bool value) async {
    if (!value) {
      _asked = false;
      await _write(false);
      return _read();
    }
    final current = await _read();
    if (current.allowed) {
      await _write(true);
      return _read();
    }
    // No permission yet: ask Android and keep the opt-in off until it is
    // granted, so a refusal cannot leave the switch claiming the popup.
    _asked = true;
    try {
      await _openSettings();
    } catch (_) {
      _asked = false;
    }
    return _read();
  }

  /// Call when the app comes back, so a permission granted on the Android
  /// screen completes the tap that opened it.
  Future<OverlayStatus> resume() async {
    if (!_asked) return _read();
    _asked = false;
    final current = await _read();
    if (current.allowed && !current.enabled) await _write(true);
    return _read();
  }
}
