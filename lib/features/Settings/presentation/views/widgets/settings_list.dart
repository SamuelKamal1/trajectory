import 'package:trajectory/core/app_version.dart';
import 'package:trajectory/core/widgets/planning_style.dart';
import 'release_help.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:trajectory/core/locale/locale_cubit.dart';
import 'package:trajectory/core/notifications/notification_service.dart';
import 'package:trajectory/core/notifications/overlay_opt_in.dart';
import 'package:trajectory/core/theme/theme_cubit.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/Goals/data/database/goal_database.dart';
import 'package:trajectory/features/Settings/presentation/views/widgets/backup_settings_section.dart';
import 'package:trajectory/features/Settings/presentation/views/widgets/settings_divider.dart';
import 'package:trajectory/features/Settings/presentation/views/widgets/settings_list_item.dart';

class SettingsList extends StatefulWidget {
  const SettingsList({super.key, this.overlayOptIn});

  /// Injected by tests; the app uses the shared default.
  final OverlayOptIn? overlayOptIn;

  @override
  State<SettingsList> createState() => _SettingsListState();
}

class _SettingsListState extends State<SettingsList>
    with WidgetsBindingObserver {
  late final OverlayOptIn _optIn = widget.overlayOptIn ?? OverlayOptIn();
  static const _notificationsKey = 'notificationsEnabled';
  static const _prioritySchedulingKey = 'priority_scheduling';

  bool _notificationsEnabled = true;
  bool _notificationsAllowed = true;
  bool _priorityScheduling = true;
  bool _overlayEnabled = false;
  bool _overlayAllowed = false;
  TimeOfDay _reminderTime = const TimeOfDay(
    hour: NotificationService.defaultReminderHour,
    minute: NotificationService.defaultReminderMinute,
  );
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadSettings();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Coming back from an Android permission screen: finish a popup tap and
    // re-read the notification permission, which the user may have changed.
    if (state == AppLifecycleState.resumed) {
      _onResumed();
    }
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final time = await notificationService.reminderTime();
    if (!mounted) {
      return;
    }
    setState(() {
      _notificationsEnabled = prefs.getBool(_notificationsKey) ?? true;
      _reminderTime = TimeOfDay(hour: time.hour, minute: time.minute);
      _loaded = true;
    });
    // Read the permission-backed switches before any database work, so they
    // never show a stale value while the read lands.
    await _refreshNotificationPermission();
    await _refreshOverlayStatus();
    // The planning flag lives next to the daily budget in the goal
    // database; apply it whenever the read lands.
    final db = await GoalDatabase().database;
    final rows = await db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: [_prioritySchedulingKey],
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _priorityScheduling =
          rows.isEmpty || (rows.single['value'] as String) != '0';
    });
  }

  /// Reads the stored popup opt-in and the Android permission, so the switch
  /// shows what can actually run rather than what was last tapped.
  Future<void> _refreshOverlayStatus() async {
    try {
      final status = await _optIn.read();
      if (!mounted) return;
      setState(() {
        _overlayEnabled = status.enabled;
        _overlayAllowed = status.allowed;
      });
    } catch (_) {
      // Overlay status is best-effort; the toggle still works without it.
    }
  }

  /// Reads the notification permission so the switch follows Android, not
  /// only the stored preference. Passive: it never prompts and never
  /// reschedules, so opening Settings changes nothing on screen or on disk.
  Future<void> _refreshNotificationPermission() async {
    final allowed = await notificationService.permissionGranted();
    if (!mounted) return;
    setState(() => _notificationsAllowed = allowed);
  }

  /// A tap on the popup switch: Android is asked first and the opt-in is kept
  /// only when it is granted, so the switch never claims a popup that cannot
  /// appear.
  Future<void> _setOverlayEnabled(bool value) async {
    try {
      final status = await _optIn.toggle(value);
      if (!mounted) return;
      setState(() {
        _overlayEnabled = status.enabled;
        _overlayAllowed = status.allowed;
      });
    } catch (_) {
      // Leave the switch where it was if the platform call fails.
    }
  }

  /// Back from an Android screen: finish a popup tap, then re-read the
  /// notification permission.
  Future<void> _onResumed() async {
    try {
      final status = await _optIn.resume();
      if (mounted) {
        setState(() {
          _overlayEnabled = status.enabled;
          _overlayAllowed = status.allowed;
        });
      }
    } catch (_) {}
    await _refreshNotificationPermission();
  }

  Future<void> _setNotificationsEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    if (!value) {
      setState(() => _notificationsEnabled = false);
      await prefs.setBool(_notificationsKey, false);
      await notificationService.applyEnabled(false);
      await _refreshNotificationPermission();
      return;
    }
    // The stored preference is the user's intent and stays on, but the switch
    // only turns on once Android has granted notifications.
    await prefs.setBool(_notificationsKey, true);
    if (mounted) setState(() => _notificationsEnabled = true);
    await notificationService.applyEnabled(true);
    await _refreshNotificationPermission();
  }

  /// Toggles budget-aware priority scheduling and replans right away so
  /// the change is visible without leaving the screen.
  Future<void> _setPriorityScheduling(bool value) async {
    setState(() {
      _priorityScheduling = value;
    });
    final db = await GoalDatabase().database;
    await db.rawInsert(
      'INSERT OR REPLACE INTO app_settings(key,value) VALUES(?,?)',
      [_prioritySchedulingKey, value ? '1' : '0'],
    );
    if (mounted) {
      await context.read<DailyActionCubit>().loadToday();
    }
  }

  /// Shared switch styling used by the settings toggles.
  Widget _switch(bool value, ValueChanged<bool>? onChanged) {
    return Switch(
      value: value,
      onChanged: onChanged,
      activeThumbColor:
          (Theme.of(context).colorScheme.brightness == Brightness.light
          ? const Color(0xFF006B64)
          : const Color(0xFF66E0D4)),
      activeTrackColor:
          (Theme.of(context).colorScheme.brightness == Brightness.light
                  ? const Color(0xFF006B64)
                  : const Color(0xFF66E0D4))
              .withValues(alpha: 0.15),
      inactiveThumbColor: Colors.grey[400],
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    );
  }

  Future<void> _pickReminderTime() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    var start = _reminderTime.hour * 60 + _reminderTime.minute;
    var end = prefs.getInt('reminderEndMinutes') ?? 1260;
    var interval = prefs.getInt('reminderIntervalMinutes') ?? 120;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) {
          String time(int m) =>
              TimeOfDay(hour: m ~/ 60, minute: m % 60).format(ctx);
          Future<void> pick(bool first) async {
            final m = first ? start : end;
            final value = await showTimePicker(
              context: ctx,
              initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60),
            );
            if (value != null) {
              update(() {
                if (first) {
                  start = value.hour * 60 + value.minute;
                } else {
                  end = value.hour * 60 + value.minute;
                }
              });
            }
          }

          return AlertDialog(
            backgroundColor: Theme.of(ctx).colorScheme.surface,
            surfaceTintColor: Colors.transparent,
            shape: PlanningStyle.shape(ctx),
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 24,
            ),
            title: Text(ar ? 'مواعيد تذكير الأهداف' : 'Goal reminder hours'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(ar ? 'بداية التنبيه' : 'Start'),
                    trailing: TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: Theme.of(ctx).colorScheme.onSurface,
                      ),
                      onPressed: () => pick(true),
                      child: Text(time(start)),
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(ar ? 'نهاية التنبيه' : 'End'),
                    trailing: TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: Theme.of(ctx).colorScheme.onSurface,
                      ),
                      onPressed: () => pick(false),
                      child: Text(time(end)),
                    ),
                  ),
                  DropdownButtonFormField<int>(
                    initialValue: interval,
                    isExpanded: true,
                    decoration: PlanningStyle.input(
                      ctx,
                      ar ? 'الفاصل بين التذكيرات' : 'Reminder interval',
                    ),
                    items: [30, 60, 120, 180, 240]
                        .map(
                          (n) => DropdownMenuItem(
                            value: n,
                            child: Text('$n ${ar ? 'دقيقة' : 'minutes'}'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => update(() => interval = v ?? 120),
                  ),
                  if (end < start)
                    Text(
                      ar
                          ? 'اختار نهاية بعد البداية في نفس اليوم'
                          : 'End must follow start on the same day',
                      style: const TextStyle(color: Colors.red),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(ctx).colorScheme.onSurface,
                ),
                onPressed: () => Navigator.pop(ctx),
                child: Text(context.l10n.cancel),
              ),
              FilledButton(
                style: PlanningStyle.button(ctx),
                onPressed: end < start ? null : () => Navigator.pop(ctx, true),
                child: Text(context.l10n.saveChanges),
              ),
            ],
          );
        },
      ),
    );
    if (accepted != true) return;
    await notificationService.applyWindow(start, end, interval);
    if (mounted) {
      setState(
        () => _reminderTime = TimeOfDay(hour: start ~/ 60, minute: start % 60),
      );
    }
  }

  Future<void> _pickTheme(BuildContext context) async {
    final cubit = context.read<ThemeCubit>();
    final selected = await showDialog<ThemeMode>(
      context: context,
      builder: (dialogContext) {
        return SimpleDialog(
          title: Text(context.l10n.theme),
          children: [
            for (final mode in ThemeMode.values)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(dialogContext, mode),
                child: Row(
                  children: [
                    Icon(
                      cubit.state == mode
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color:
                          (Theme.of(context).colorScheme.brightness ==
                              Brightness.light
                          ? const Color(0xFF006B64)
                          : const Color(0xFF66E0D4)),
                    ),
                    const SizedBox(width: 8),
                    Text(_themeLabel(context, mode)),
                  ],
                ),
              ),
          ],
        );
      },
    );
    if (selected != null) {
      await cubit.setMode(selected);
    }
  }

  static String _themeLabel(BuildContext context, ThemeMode mode) =>
      switch (mode) {
        ThemeMode.system => context.l10n.themeSystem,
        ThemeMode.light => context.l10n.themeLight,
        ThemeMode.dark => context.l10n.themeDark,
      };

  static String _languageLabel(BuildContext context, Locale? locale) =>
      switch (locale?.languageCode) {
        'ar' => 'العربية',
        'en' => 'English',
        _ => context.l10n.themeSystem,
      };

  Future<void> _pickLanguage(BuildContext context) async {
    final cubit = context.read<LocaleCubit>();
    final options = <(String, Locale?)>[
      (context.l10n.themeSystem, null),
      ('English', const Locale('en')),
      ('العربية', const Locale('ar')),
    ];
    final selected = await showDialog<Locale?>(
      context: context,
      builder: (dialogContext) {
        return SimpleDialog(
          title: Text(context.l10n.language),
          children: [
            for (final (label, locale) in options)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(dialogContext, locale),
                child: Row(
                  children: [
                    Icon(
                      cubit.state?.languageCode == locale?.languageCode
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color:
                          (Theme.of(context).colorScheme.brightness ==
                              Brightness.light
                          ? const Color(0xFF006B64)
                          : const Color(0xFF66E0D4)),
                    ),
                    const SizedBox(width: 8),
                    Text(label),
                  ],
                ),
              ),
          ],
        );
      },
    );
    if (selected != null || cubit.state != null) {
      await cubit.setLocale(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    // The reminder row follows the switch: on only when the stored
    // preference and the Android permission are both there.
    final reminderOn = _notificationsEnabled && _notificationsAllowed;
    return SingleChildScrollView(
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 10,
              offset: Offset(0, 5),
            ),
          ],
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            SettingsListItem(
              icon: Icons.notifications_outlined,
              title: context.l10n.notifications,
              trailing: _switch(
                reminderOn,
                _loaded ? _setNotificationsEnabled : null,
              ),
            ),
            ValueListenableBuilder<ReminderStatus>(
              valueListenable: notificationService.status,
              builder: (context, status, _) =>
                  ![
                    ReminderStatus.permissionDenied,
                    ReminderStatus.failed,
                    ReminderStatus.unavailable,
                  ].contains(status)
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),
                      child: Column(
                        children: [
                          Text(switch (status) {
                            ReminderStatus.unchecked =>
                              context.l10n.reminderUnchecked,
                            ReminderStatus.off => context.l10n.reminderOff,
                            ReminderStatus.scheduled =>
                              context.l10n.reminderScheduled,
                            ReminderStatus.permissionDenied =>
                              context.l10n.reminderDenied,
                            ReminderStatus.failed =>
                              context.l10n.reminderFailed,
                            ReminderStatus.unavailable =>
                              context.l10n.reminderUnavailable,
                          }),
                          TextButton(
                            onPressed: () => notificationService.syncOnLaunch(),
                            style: TextButton.styleFrom(
                              foregroundColor: Theme.of(
                                context,
                              ).colorScheme.onSurface,
                            ),
                            child: Text(context.l10n.reminderRecheck),
                          ),
                        ],
                      ),
                    ),
            ),
            SettingsDivider(),
            SettingsListItem(
              icon: Icons.schedule_outlined,
              title: context.l10n.dailyReminderTime,
              trailing: TextButton(
                key: const ValueKey('reminder-window'),
                onPressed: _loaded && reminderOn ? _pickReminderTime : null,
                child: Text(
                  _reminderTime.format(context),
                  style: Styles.textStyle14(context).copyWith(
                    color: reminderOn
                        ? (Theme.of(context).colorScheme.brightness ==
                                  Brightness.light
                              ? const Color(0xFF006B64)
                              : const Color(0xFF66E0D4))
                        : Colors.grey,
                  ),
                ),
              ),
            ),
            SettingsDivider(),
            SettingsListItem(
              icon: Icons.picture_in_picture_alt_outlined,
              title: releaseText(
                context,
                'نافذة تذكير فوق التطبيقات',
                'Popup over other apps',
              ),
              trailing: _switch(
                _overlayEnabled && _overlayAllowed,
                _loaded ? _setOverlayEnabled : null,
              ),
            ),
            SettingsDivider(),
            SettingsListItem(
              icon: Icons.alarm_outlined,
              title: releaseText(
                context,
                'دقة التذكيرات والبطارية',
                'Reminder timing & battery',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context)
                  .push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ReminderHelpView(),
                    ),
                  )
                  // The sub-page can toggle the same popup switch; re-read
                  // the stored value when it pops so both pages agree.
                  .then((_) => _refreshOverlayStatus()),
            ),
            SettingsDivider(),
            SettingsListItem(
              icon: Icons.low_priority_rounded,
              title: context.l10n.priorityScheduling,
              trailing: _switch(
                _priorityScheduling,
                _loaded ? _setPriorityScheduling : null,
              ),
            ),
            SettingsDivider(),
            SettingsListItem(
              icon: Icons.dark_mode_outlined,
              title: context.l10n.theme,
              trailing: TextButton(
                onPressed: () => _pickTheme(context),
                child: Text(
                  _themeLabel(context, context.watch<ThemeCubit>().state),
                  style: Styles.textStyle14(context).copyWith(
                    color:
                        (Theme.of(context).colorScheme.brightness ==
                            Brightness.light
                        ? const Color(0xFF006B64)
                        : const Color(0xFF66E0D4)),
                  ),
                ),
              ),
            ),
            SettingsDivider(),
            SettingsListItem(
              icon: Icons.language_outlined,
              title: context.l10n.language,
              trailing: TextButton(
                onPressed: () => _pickLanguage(context),
                child: Text(
                  _languageLabel(context, context.watch<LocaleCubit>().state),
                  style: Styles.textStyle14(context).copyWith(
                    color:
                        (Theme.of(context).colorScheme.brightness ==
                            Brightness.light
                        ? const Color(0xFF006B64)
                        : const Color(0xFF66E0D4)),
                  ),
                ),
              ),
            ),
            SettingsDivider(),
            BackupSettingsSection(onRestored: _loadSettings),
            SettingsDivider(),
            SettingsListItem(
              icon: Icons.privacy_tip_outlined,
              title: releaseText(context, 'سياسة الخصوصية', 'Privacy policy'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PrivacyPolicyView(),
                ),
              ),
            ),
            SettingsDivider(),
            // About: app name + exact build, at the bottom of the list.
            SettingsListItem(
              icon: Icons.info_outline,
              title: 'Trajectory',
              trailing: Text(
                appVersionName,
                style: Styles.textStyle14(context).copyWith(color: Colors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
