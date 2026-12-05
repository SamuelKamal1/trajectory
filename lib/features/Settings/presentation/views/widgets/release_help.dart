import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/notifications/goal_reminder_bridge.dart';
import 'package:trajectory/core/notifications/overlay_opt_in.dart';
import 'package:trajectory/core/notifications/notification_service.dart';
import 'package:trajectory/core/widgets/planning_style.dart';

bool releaseArabic(BuildContext c) =>
    Localizations.localeOf(c).languageCode == 'ar';
String releaseText(BuildContext c, String ar, String en) =>
    releaseArabic(c) ? ar : en;

class PrivacyPolicyView extends StatelessWidget {
  const PrivacyPolicyView({super.key});
  @override
  Widget build(BuildContext c) {
    final ar = releaseArabic(c);
    final sections = ar
        ? const [
            [
              'بياناتك على جهازك',
              'Trajectory يحفظ أهدافك وملاحظاتك وسجل إجراءاتك وتقدمك وإعداداتك في مساحة التطبيق على جهازك. لا يوجد حساب أو خادم للتطبيق أو إعلانات أو تحليلات أو إرسال تلقائي لتقارير الأعطال. نسخة أندرويد هذه لا تطلب إذن الإنترنت.',
            ],
            [
              'النسخ الاحتياطي والنقل',
              'تصدير JSON يكتب نسخة غير مشفرة في المكان الذي تختاره، وقد يكون مزود تخزين سحابي. أنت تتحكم في اختيار المكان ومشاركة الملف. النسخ إلى الحافظة قد يجعل النص متاحاً لتطبيقات أو لوحات مفاتيح أخرى حسب إعدادات جهازك. احتفظ بالملف بعيداً عن الآخرين.',
            ],
            [
              'نسخ أندرويد التلقائي',
              'هذه النسخة تعطل النسخ السحابي التلقائي وتطلب استبعاد بيانات التطبيق من نقل أندرويد التلقائي. لا تمحو أي نسخ نظام سابقة. قد يختلف سلوك نقل الجهاز لدى بعض الشركات؛ لا تعتمد عليه. استخدم التصدير اليدوي وتحقق من الاستعادة.',
            ],
            [
              'التذكيرات والخصوصية',
              'التذكيرات محلية وتقرأ إجراءات اليوم من قاعدة البيانات. النافذة العائمة اختيارية بإذن ظهور فوق التطبيقات، وتعرض عدد الإجراءات بدون عناوين الأهداف لحد الإغلاق أو نهاية نافذة اليوم، مع زر إغلاق وإشعار مستمر فيه إيقاف. إعدادها وإذنها مرتبطان بالجهاز ولا يُنقلان بالنسخة الاحتياطية. قد يظهر عنوان هدفك على شاشة القفل حسب إعدادات أندرويد. يمكنك إخفاء المحتوى أو تعطيل الإشعارات من إعدادات النظام أو التطبيق. عند منح إذن المنبّهات الدقيقة يُطلب توقيت دقيق، وإلا فالتوقيت تقريبي. قد تؤخر قيود الجهاز الإشعارات أو تمنعها، ولا نجمع بيانات عن وصولها.',
            ],
            [
              'الحذف والاستعادة',
              'يمكنك حذف هدف من التطبيق. مسح بيانات التطبيق أو إزالته يحذف بياناته المحلية، لكن لا يحذف ملفات JSON التي صدرتها أو نسخ النظام السابقة. احذفها بنفسك من مزود التخزين عند الحاجة. الاستيراد قد يستبدل سجلاً بنفس المعرف؛ الاستعادة الكاملة تستبدل كل الأهداف والسجلات بعد تأكيد واضح.',
            ],
            [
              'الإعدادات والأذونات',
              'النسخة اليدوية الجديدة تشمل اللغة والمظهر والتذكيرات والتهيئة. إذنا إشعارات أندرويد والمنبّهات الدقيقة لا يُنقلان في الملف، ويجب منحه على الجهاز الجديد. النسخ القديمة قد لا تحتوي على إعدادات التطبيق. لا نطلب موقعك أو جهات اتصالك.',
            ],
            [
              'حول هذه السياسة',
              'آخر تحديث: ٢٤ نوفمبر ٢٠٢٦. هذه سياسة النسخة التجريبية الحالية فقط، وليست وعداً بميزات سحابية. أرسل الأسئلة والملاحظات إلى الشخص الذي أعطاك النسخة التجريبية. قبل النشر العام يجب توفير جهة اتصال عامة للمطور.',
            ],
          ]
        : const [
            [
              'Your data on your device',
              'Trajectory stores goals, notes, action history, progress and settings in the app’s storage on your device. There is no app account, backend, advertising, analytics or automatic crash reporting. This Android build does not request Internet permission.',
            ],
            [
              'Backups and transfers',
              'JSON export writes an unencrypted copy to the location you choose, which may be a cloud-storage provider. You control the location and sharing. Copying to the clipboard may expose text to other apps or keyboards depending on your device settings. Keep backup files private.',
            ],
            [
              'Android automatic backup',
              'This build disables automatic cloud backup and requests exclusion from Android device transfer. It does not erase earlier system backups. Some manufacturers may handle device transfer differently; do not rely on it. Use manual export and verify a restore.',
            ],
            [
              'Reminders and privacy',
              'Local reminders read today’s actions from the database. An optional, separately permitted overlay shows the action count without goal titles until dismissed or the daily window ends, with a Close button and an ongoing notification with Stop. Its opt-in and system permission stay device-local and are not transferred in backups. Your goal title may appear on the lock screen according to Android settings. Hide content or disable notifications in system or app settings. With user-granted exact-alarm access, Android is asked for precise timing; otherwise timing is approximate. Device restrictions can still delay or block alerts. We do not collect delivery data.',
            ],
            [
              'Deletion and restore',
              'You can delete a goal in the app. Clearing app data or uninstalling removes local app data, but not exported JSON files or earlier system backups. Delete those separately from your storage provider when needed. Import can overwrite matching records; full restore replaces all goals and history after explicit confirmation.',
            ],
            [
              'Settings and permissions',
              'New manual backups include language, theme, reminders and onboarding preferences. Android notification and exact-alarm permissions are not portable and must be granted on the new device. Older backups may not include app preferences. We do not request your location or contacts.',
            ],
            [
              'About this policy',
              'Updated 24 November 2026. This policy describes the current beta only, not future cloud features. Send questions and feedback to the person who gave you this beta. A public developer contact must be provided before public release.',
            ],
          ];
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'سياسة الخصوصية' : 'Privacy policy')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          for (final s in sections)
            Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s[0],
                    style: Theme.of(c).textTheme.titleMedium?.copyWith(
                      color: PlanningStyle.accent(c),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(s[1], style: const TextStyle(height: 1.6)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class ReminderHelpView extends StatefulWidget {
  const ReminderHelpView({super.key, this.overlayOptIn});

  /// Injected by tests; the app uses the shared default.
  final OverlayOptIn? overlayOptIn;
  @override
  State<ReminderHelpView> createState() => _ReminderHelpViewState();
}

class _ReminderHelpViewState extends State<ReminderHelpView>
    with WidgetsBindingObserver {
  bool? exact;
  bool overlayAllowed = false;
  bool overlayEnabled = false;
  late final OverlayOptIn _optIn = widget.overlayOptIn ?? OverlayOptIn();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    try {
      final v = await GoalReminderBridge.exactAllowed();
      // A popup tap that sent the user to Android finishes here once the
      // permission is granted.
      final overlay = await _optIn.resume();
      if (mounted) {
        setState(() {
          exact = v;
          overlayAllowed = overlay.allowed;
          overlayEnabled = overlay.enabled;
        });
      }
    } catch (_) {
      if (mounted) setState(() => exact = null);
    }
    await notificationService.syncOnLaunch();
  }

  Future<void> _settings(String kind) async {
    try {
      await GoalReminderBridge.openSettings(kind);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              releaseText(
                context,
                'افتح إعدادات أندرويد ثم التطبيقات ثم Trajectory.',
                'Open Android Settings, Apps, then Trajectory.',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(
      title: Text(releaseText(c, 'ضبط التذكيرات', 'Reminder setup')),
    ),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          releaseText(
            c,
            'التوقيت الدقيق بإذن منك',
            'Precise timing with your permission',
          ),
          style: Theme.of(c).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        Text(
          releaseText(
            c,
            'للتذكيرات المحددة بوقت، امنح Trajectory إذن «المنبّهات والتذكيرات» في أندرويد. الإذن اختياري ويمكن سحبه. من دونه تعمل تذكيرات تقريبية قد تتأخر. لا نطلب إعفاء تلقائياً من توفير البطارية.',
            'For time-specific reminders, allow Trajectory in Android’s Alarms & reminders settings. Access is optional and revocable. Without it, approximate reminders can be delayed. We do not request an automatic battery-optimization exemption.',
          ),
          style: const TextStyle(height: 1.6),
        ),
        const SizedBox(height: 16),
        Text(
          releaseText(
            c,
            exact == true
                ? 'وصول المنبّهات الدقيقة: مسموح على الجهاز. لا يثبت وصول الإشعارات.'
                : exact == false
                ? 'وصول المنبّهات الدقيقة: غير مسموح؛ التوقيت تقريبي.'
                : 'تعذر التحقق من إذن المنبّهات الدقيقة. افتح إعدادات أندرويد.',
            exact == true
                ? 'Exact alarm access: allowed on this device. This does not prove notification delivery.'
                : exact == false
                ? 'Exact alarm access: not allowed; timing is approximate.'
                : 'Exact alarm access could not be checked. Open Android settings.',
          ),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () => _settings('exact'),
          style: PlanningStyle.button(c),
          child: Text(
            releaseText(
              c,
              'إذن المنبّهات والتذكيرات',
              'Alarms & reminders access',
            ),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: PlanningStyle.accent(c),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: () => _settings('notifications'),
          child: Text(
            releaseText(c, 'إعدادات الإشعارات', 'Notification settings'),
          ),
        ),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: PlanningStyle.accent(c),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: () => _settings('battery'),
          child: Text(
            releaseText(
              c,
              'إعدادات التطبيق والبطارية',
              'App & battery settings',
            ),
          ),
        ),
        const SizedBox(height: 20),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            releaseText(
              c,
              'نافذة تذكير فوق التطبيقات',
              'Popup over other apps',
            ),
          ),
          subtitle: Text(
            releaseText(
              c,
              'اختيارية. بدون مؤقت إغلاق، وتنتظر فتح القفل. إشعار مستمر فيه إيقاف.',
              'Optional. No auto-close timer; waits for unlock. Ongoing notification with Stop.',
            ),
          ),
          value: overlayEnabled && overlayAllowed,
          activeThumbColor:
              (Theme.of(c).colorScheme.brightness == Brightness.light
              ? const Color(0xFF006B64)
              : const Color(0xFF66E0D4)),
          activeTrackColor:
              (Theme.of(c).colorScheme.brightness == Brightness.light
                      ? const Color(0xFF006B64)
                      : const Color(0xFF66E0D4))
                  .withValues(alpha: 0.15),
          inactiveThumbColor: Colors.grey[400],
          trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
          onChanged: (v) async {
            final status = await _optIn.toggle(v);
            if (!mounted) return;
            setState(() {
              overlayAllowed = status.allowed;
              overlayEnabled = status.enabled;
            });
          },
        ),
        if (overlayEnabled && !overlayAllowed)
          Text(
            releaseText(
              c,
              'الإذن غير مسموح: الإشعارات فقط. اسمح بالظهور فوق التطبيقات لتفعيل النافذة.',
              'Overlay access is not allowed: notifications only. Allow display over other apps to use the popup.',
            ),
          ),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: PlanningStyle.accent(c),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: () => _settings('overlay'),
          child: Text(
            releaseText(
              c,
              'إذن الظهور فوق التطبيقات',
              'Display over other apps access',
            ),
          ),
        ),
        Text(
          releaseText(
            c,
            'بتفضل لحد ما تقفلها أو الإجراءات تخلص أو نافذة التذكير اليومية تنتهي. لو الشاشة مقفولة بتنتظر فتح القفل، ومش بتفتح الشاشة بنفسها. ممكن النظام يوقف الخدمة. مش نافذة إجبارية: ممكن تقفلها، وده مش بيوقف التذكيرات الجاية. بتظهر لو فيه إجراءات متاحة لليوم، والتخطي بيقفل الإجراء ده فقط. إشعار مستمر فيه إيقاف بيبقى موجود وقت الانتظار أو العرض. ممكن يزيد استهلاك البطارية. مش مضمونة فوق كل التطبيقات. إيقاف التطبيق إجبارياً أو قيود البطارية ممكن يمنعوها. عناوين أهدافك مش بتظهر في النافذة. تقدر تقفل الميزة في أي وقت.',
            'Stays until dismissed, actions clear or the daily reminder window ends. If locked, it waits for unlock without waking the screen. Android may still stop the service. This is not a blocking popup. Close it without stopping later reminders. It appears only for today’s actionable tasks; Skip closes that occurrence. An ongoing notification with Stop remains while waiting or displayed. Battery use may increase. It cannot cover the lock screen or every app. Force-stop or battery restrictions can block it. Goal titles are not shown in the popup. You can turn it off at any time.',
          ),
          style: const TextStyle(height: 1.6),
        ),
        const SizedBox(height: 20),
        Text(
          releaseText(
            c,
            'داخل صفحة التطبيق في إعدادات أندرويد، راجع الإشعارات والبطارية والسماح بالعمل في الخلفية حسب هاتفك. قد تعرض سامسونج أو شاومي أو غيرها خيارات سكون أو تشغيل تلقائي. غيّرها فقط إن أردت، وقد يزيد استهلاك البطارية.',
            'In Android app settings, review notifications, battery and background activity options for your phone. Samsung, Xiaomi and others may offer sleeping-app or auto-start controls. Change them only if you choose; battery use may increase.',
          ),
          style: const TextStyle(height: 1.6),
        ),
        const SizedBox(height: 20),
        Text(
          releaseText(
            c,
            'لا إرسال بعد وقت النهاية المختار. مع الإذن الدقيق يُطلب آخر موعد في وقته؛ عند التوقيت التقريبي يُقدّم آخر موعد قريب من النهاية حتى ٣٠ دقيقة لإتاحة التأخير. هذا يقلل احتمال ضياعه ولا يضمن وصوله. إيقاف التطبيق إجبارياً أو قيود الجهاز قد تمنع التنبيه حتى مع الإذن. افتح التطبيق بعد التحديث أو تغيير الأذونات أو الإيقاف الإجباري.',
            'No alerts after your chosen end time. With exact access the last slot is requested at its chosen time; in approximate mode a final slot near the end is moved up to 30 minutes earlier to allow for delays. This reduces, but cannot eliminate, missed alerts. Force-stop or device restrictions can block reminders even with access. Reopen after updates, permission changes or force-stop.',
          ),
          style: const TextStyle(height: 1.6),
        ),
      ],
    ),
  );
}
