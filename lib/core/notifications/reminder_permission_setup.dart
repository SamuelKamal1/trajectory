import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'goal_reminder_bridge.dart';
import 'notification_service.dart';

/// This is a device-local permission attempt, never a portable preference.
class ReminderPermissionSetup {
  static const attemptedKey = 'reminderPermissionSetupV1';
  static const overlayAttemptedKey = 'overlayPermissionSetupV1';
  ReminderPermissionSetup({
    required this.preferences,
    required this.needs,
    required this.requestNotifications,
    required this.requestExact,
    required this.requestOverlay,
    required this.sync,
  });
  final Future<SharedPreferences> Function() preferences;
  final Future<({bool notifications, bool exact, bool overlay})> Function() needs;
  final Future<void> Function() requestNotifications;
  final Future<void> Function() requestExact;
  final Future<void> Function() requestOverlay;
  final Future<void> Function() sync;
  bool _running = false;

  factory ReminderPermissionSetup.android() => ReminderPermissionSetup(
    preferences: SharedPreferences.getInstance,
    needs: () async {
      final result = await GoalReminderBridge.channel
          .invokeMapMethod<String, dynamic>('permissionNeeds');
      return (
        notifications: result?['notifications'] == true,
        exact: result?['exact'] == true,
        overlay: result?['overlay'] == true,
      );
    },
    requestNotifications: () async {
      await notificationService.requestUserPermission();
    },
    requestExact: () async {
      await GoalReminderBridge.channel.invokeMethod('requestExact');
    },
    requestOverlay: () async {
      await GoalReminderBridge.channel.invokeMethod('requestOverlay');
    },
    sync: () => notificationService.syncOnLaunch(),
  );

  Future<void> run(Future<void> Function(PermissionStage) show) async {
    if (_running) return;
    _running = true;
    try {
      final p = await preferences();
      // Never consume the attempt before the user finishes onboarding.
      if (p.getBool('onboardingSeen') != true) return;
      if (p.getBool('notificationsEnabled') == false) return;
      final firstAttempt = p.getBool(attemptedKey) != true;
      // The popup prompt has its own one-time key so installs that already
      // saw the notification and exact-alarm prompts are still asked once.
      final overlayAttempt = p.getBool(overlayAttemptedKey) != true;
      if (!firstAttempt && !overlayAttempt) return;
      // Persist before leaving for a system screen. No repeat after denial,
      // interrupted Activity, process death, or a later version update.
      if (firstAttempt && !await p.setBool(attemptedKey, true)) return;
      if (overlayAttempt && !await p.setBool(overlayAttemptedKey, true)) {
        return;
      }
      final required = await needs();
      if (firstAttempt && required.notifications) {
        await show(PermissionStage.notifications);
        await requestNotifications();
      }
      if (firstAttempt && required.exact) {
        await show(PermissionStage.exact);
        await requestExact();
      }
      if (overlayAttempt && required.overlay) {
        await show(PermissionStage.overlay);
        await requestOverlay();
      }
    } finally {
      _running = false;
      await sync();
    }
  }
}

enum PermissionStage { notifications, exact, overlay }

/// App-owned explanation only. Android owns and renders its permission screens.
class ReminderPermissionCard extends StatelessWidget {
  const ReminderPermissionCard({super.key, required this.stage});
  final PermissionStage stage;
  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final c = Theme.of(context).colorScheme;
    final exact = stage == PermissionStage.exact;
    final overlay = stage == PermissionStage.overlay;
    final accent = c.brightness == Brightness.dark
        ? const Color(0xFF79E7DD)
        : const Color(0xFF006B62);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.outlineVariant),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                overlay
                    ? Icons.picture_in_picture_alt_rounded
                    : exact
                    ? Icons.alarm_rounded
                    : Icons.notifications_outlined,
                color: accent,
                size: 30,
              ),
              const SizedBox(height: 16),
              Text(
                ar
                    ? (overlay
                          ? 'نافذة التذكير فوق التطبيقات'
                          : exact
                          ? 'تذكيرات في وقتها'
                          : 'تذكيرات إجراءات اليوم')
                    : (overlay
                          ? 'Reminder popup over other apps'
                          : exact
                          ? 'Reminders on time'
                          : 'Today\'s action reminders'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Text(
                ar
                    ? (overlay
                          ? 'فعّل «العرض فوق التطبيقات الأخرى» لـ Trajectory في شاشة أندرويد التالية علشان نافذة التذكير تظهرلك فوق أي تطبيق.'
                          : exact
                          ? 'فعّل «السماح بضبط المنبّهات والتذكيرات» في شاشة أندرويد التالية علشان التذكيرات تكون دقيقة.'
                          : 'اسمح بالإشعارات في رسالة أندرويد علشان يوصلك تذكير بإجراءات اليوم.')
                    : (overlay
                          ? 'Turn on "Display over other apps" for Trajectory on the next Android screen so the reminder popup can appear over other apps.'
                          : exact
                          ? 'Turn on "Allow setting alarms and reminders" on the next Android screen for precise reminders.'
                          : 'Allow notifications in the Android prompt to receive reminders for today\'s actions.'),
              ),
              const SizedBox(height: 12),
              Text(
                ar
                    ? 'لو رفضت، مش هنسألك تلقائي تاني. تقدر تغيّر الصلاحيات من إعدادات التطبيق.'
                    : 'If you decline, we will not ask again automatically. You can change permissions from app settings.',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: c.onSurfaceVariant),
              ),
              const SizedBox(height: 20),
              LinearProgressIndicator(
                color: accent,
                backgroundColor: c.surfaceContainerHighest,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ReminderPermissionGate extends StatefulWidget {
  const ReminderPermissionGate({super.key, required this.child, this.setup});
  final Widget child;
  final ReminderPermissionSetup? setup;
  @override
  State<ReminderPermissionGate> createState() => _ReminderPermissionGateState();
}

class _ReminderPermissionGateState extends State<ReminderPermissionGate>
    with WidgetsBindingObserver {
  PermissionStage? _stage;
  bool _active = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    if (!Platform.isAndroid && widget.setup == null) return;
    _active = true;
    try {
      await (widget.setup ?? ReminderPermissionSetup.android()).run((
        stage,
      ) async {
        if (!mounted) return;
        setState(() => _stage = stage);
        // Let the localized explanation paint before Android opens its UI.
        await WidgetsBinding.instance.endOfFrame;
        await Future<void>.delayed(const Duration(milliseconds: 2200));
      });
    } catch (_) {
      // Settings help remains available if the device cannot open its screen.
    } finally {
      _active = false;
      if (mounted) setState(() => _stage = null);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_active) {
      notificationService.syncOnLaunch();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      widget.child,
      if (_stage != null)
        Positioned.fill(
          child: Material(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: SafeArea(
              child: SingleChildScrollView(
                child: ReminderPermissionCard(stage: _stage!),
              ),
            ),
          ),
        ),
    ],
  );
}
