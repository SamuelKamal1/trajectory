// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get goalsOperationError => 'العملية ماكملتش. جرّب تاني.';

  @override
  String get dismissNotice => 'إخفاء';

  @override
  String get quantityPlanInfeasible => 'الشغل مش هيلحق يخلص في الميعاد. زوّد الأيام أو الحد اليومي، أو أجّل الموعد.';

  @override
  String get appTitle => 'Trajectory';

  @override
  String get onboardingWelcomeTitle => 'مرحبًا بك في Trajectory';

  @override
  String get onboardingTrackTitle => 'تتبّع تقدّمك';

  @override
  String get onboardingAchieveTitle => 'حقّق أهدافك';

  @override
  String get next => 'التالي';

  @override
  String get back => 'رجوع';

  @override
  String get scheduleExpiredTitle => 'الموعد النهائي فات';

  @override
  String scheduleExpiredLine(String goal, String amount) {
    return '$goal: فاضل $amount';
  }

  @override
  String get scheduleExpiredFooter => 'مدّد الموعد عشان تعمل خطة جديدة، أو حدّث تقدّمك لو خلّصت.';

  @override
  String get scheduleUncoveredTitle => 'الخطة محتاجة تعديل';

  @override
  String scheduleUncoveredLine(String goal) {
    return '$goal: الخطة الحالية مش مغطية كل اللي فاضل قبل الموعد.';
  }

  @override
  String get scheduleUncoveredFooter => 'راجع الموعد أو الحد اليومي أو الوقت المتاح.';

  @override
  String get behindScheduleTitle => 'متأخر عن الجدول';

  @override
  String behindScheduleLine(String goal, String amount) {
    return '$goal: كان المفروض يتخلص $amount لحد النهاردة';
  }

  @override
  String get behindScheduleFooter => 'الخطة وزعتهم على الأيام اللي فاضلة، فخلّص خطة النهاردة وهتلحق.';

  @override
  String get welcome => 'مرحبًا';

  @override
  String get welcomeTagline => 'مستعد لتحقيق بعض التقدّم؟';

  @override
  String get todayPrefix => 'اليوم، ';

  @override
  String get overallProgress => 'التقدّم الإجمالي';

  @override
  String get onTrack => 'على المسار';

  @override
  String get atRisk => 'في خطر';

  @override
  String get offTrack => 'متعثّر';

  @override
  String get onTrackLower => 'على المسار';

  @override
  String get atRiskLower => 'في خطر';

  @override
  String get offTrackLower => 'متعثّر';

  @override
  String get activeGoals => 'الأهداف النشطة';

  @override
  String get seeAll => 'عرض الكل';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navGoals => 'الأهداف';

  @override
  String get navDailyActions => 'المهام اليومية';

  @override
  String actionsSummary(int completed, int total) {
    return '$completed من $total مكتمل';
  }

  @override
  String get navSettings => 'الإعدادات';

  @override
  String get today => 'اليوم';

  @override
  String get overdue => 'متأخرة';

  @override
  String get noActionsToday => 'لا توجد مهام مخططة لليوم.';

  @override
  String get noActiveGoals => 'لا توجد أهداف نشطة بعد.';

  @override
  String get noGoalsMatchFilter => 'لا توجد أهداف تطابق هذا المرشح.';

  @override
  String get showOlderOverdue => 'عرض المهام المتأخرة الأقدم';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get addGoal => 'إضافة هدف';

  @override
  String get editGoal => 'تعديل الهدف';

  @override
  String get deleteGoal => 'حذف الهدف';

  @override
  String get deleteGoalConfirm => 'هل تريد حذف الهدف؟';

  @override
  String get discardGoal => 'تجاهل الهدف';

  @override
  String get cancel => 'إلغاء';

  @override
  String get done => 'تم';

  @override
  String get saveChanges => 'حفظ التغييرات';

  @override
  String get saveProgress => 'حفظ التقدّم';

  @override
  String get updateProgress => 'تحديث التقدّم';

  @override
  String get skipAction => 'تخطي المهمة';

  @override
  String get undo => 'تراجع';

  @override
  String get complete => 'إكمال';

  @override
  String get completed => 'مكتمل';

  @override
  String get active => 'نشط';

  @override
  String get status => 'الحالة';

  @override
  String get progress => 'التقدّم';

  @override
  String get target => 'القيمة المستهدفة';

  @override
  String get currentProgress => 'التقدّم الحالي';

  @override
  String get targetValue => 'القيمة المستهدفة';

  @override
  String get currentValue => 'القيمة الحالية';

  @override
  String get unit => 'الوحدة';

  @override
  String get type => 'النوع';

  @override
  String get category => 'الفئة';

  @override
  String get schedule => 'الجدول';

  @override
  String get period => 'الفترة';

  @override
  String get startDate => 'تاريخ البدء';

  @override
  String get deadline => 'الموعد النهائي';

  @override
  String get duration => 'المدة';

  @override
  String get durationMinutes => 'المدة بالدقائق';

  @override
  String get occurrences => 'مرات التكرار';

  @override
  String get notes => 'الملاحظات';

  @override
  String get selectDate => 'اختر التاريخ';

  @override
  String get selectPeriod => 'اختر الفترة';

  @override
  String get noEndDate => 'بلا تاريخ انتهاء';

  @override
  String get ongoing => 'مستمر';

  @override
  String get notSet => 'غير محدد';

  @override
  String get quantitative => 'كمّي';

  @override
  String get recurring => 'متكرر';

  @override
  String get habit => 'عادة';

  @override
  String get quantityGoal => 'هدف كمّي';

  @override
  String get recurringHabit => 'عادة متكررة';

  @override
  String get daily => 'يومي';

  @override
  String get weekly => 'أسبوعي';

  @override
  String get monthly => 'شهري';

  @override
  String get quantity => 'الكمية';

  @override
  String get goalDetails => 'تفاصيل الهدف';

  @override
  String get requiredDailyPace => 'الوتيرة اليومية المطلوبة';

  @override
  String get completedDays => 'الأيام المكتملة';

  @override
  String get missedDays => 'الأيام الفائتة';

  @override
  String get notEnoughProgress => 'لا يوجد تقدّم كافٍ بعد';

  @override
  String get dangerZone => 'منطقة الخطر';

  @override
  String get exportData => 'تصدير البيانات';

  @override
  String get importData => 'استيراد البيانات';

  @override
  String get backupExported => 'تم تصدير النسخة الاحتياطية';

  @override
  String get copyBackup => 'نسخ النسخة الاحتياطية';

  @override
  String get importBackupConfirm => 'هل تريد استيراد نسخة احتياطية؟';

  @override
  String get chooseFile => 'اختر ملفًا';

  @override
  String get notifications => 'الإشعارات';

  @override
  String get dailyReminder => 'التذكير اليومي';

  @override
  String get dailyReminderTime => 'مواعيد تذكير الأهداف';

  @override
  String get theme => 'السمة';

  @override
  String get themeSystem => 'حسب النظام';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get noGoalSelected => 'لم يتم اختيار هدف';

  @override
  String get goalTitleEmpty => 'لا يمكن أن يكون عنوان الهدف فارغًا';

  @override
  String get itemTitleEmpty => 'لا يمكن أن يكون عنوان العنصر فارغًا';

  @override
  String get targetMustBePositive => 'يجب أن تكون القيمة المستهدفة أكبر من صفر';

  @override
  String get targetCannotBeNegative => 'لا يمكن أن تكون القيمة المستهدفة سالبة';

  @override
  String get currentCannotBeNegative => 'لا يمكن أن تكون القيمة الحالية سالبة';

  @override
  String get quantitativeRequiresUnit => 'الأهداف الكمّية تتطلب وحدة';

  @override
  String get unitCannotBeEmpty => 'لا يمكن أن تكون الوحدة فارغة';

  @override
  String get startDateRequired => 'تاريخ البدء مطلوب';

  @override
  String get deadlineBeforeStart => 'لا يمكن أن يكون الموعد النهائي قبل تاريخ البدء';

  @override
  String get recurringRequiresEndDate => 'الأهداف المتكررة تتطلب تاريخ انتهاء';

  @override
  String get durationMustBePositive => 'يجب أن تكون المدة أكبر من صفر';

  @override
  String get periodRequired => 'الفترة مطلوبة';

  @override
  String get actionIdEmpty => 'لا يمكن أن يكون معرّف المهمة فارغًا';

  @override
  String get language => 'اللغة';

  @override
  String get languageSystem => 'حسب النظام';

  @override
  String get forecastCompletion => 'الإكمال المتوقع';

  @override
  String get importMergeHint => 'يتم دمج الأهداف حسب المعرّف: الهدف الذي له نفس المعرّف ومهامه سيتم استبدالها. الأهداف غير الموجودة في النسخة الاحتياطية تبقى كما هي.';

  @override
  String get filterAll => 'الكل';

  @override
  String get welcomeBack => 'بعودتك';

  @override
  String get getStarted => 'ابدأ الآن';

  @override
  String get onboardingWelcomeDesc => 'رحلتك نحو النجاح تبدأ من هنا.';

  @override
  String get onboardingTrackDesc => 'راقب نموّك وإنجازاتك.';

  @override
  String get onboardingAchieveDesc => 'حدّد أهدافك واصعد إلى مستويات جديدة.';

  @override
  String get skipped => 'تم تخطيه';

  @override
  String get goalAction => 'مهمة الهدف';

  @override
  String get hintOccurrences => 'كم مرة في كل فترة؟';

  @override
  String get hintDurationMinutes => 'أدخل المدة بالدقائق';

  @override
  String get endDate => 'تاريخ الانتهاء';

  @override
  String get wholeNumberError => 'يجب أن تكون القيمة عددًا صحيحًا أكبر من صفر';

  @override
  String get goalType => 'نوع الهدف';

  @override
  String get quantitativeDesc => 'صفحات، دروس، كتب';

  @override
  String get recurringDesc => 'قراءة، رياضة، عادات';

  @override
  String get noGoalsYet => 'لا توجد أهداف بعد.';

  @override
  String activeGoalsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'هدف نشط',
      many: 'هدفًا نشطًا',
      few: 'أهداف نشطة',
      two: 'هدفان نشطان',
      one: 'هدف نشط',
    );
    return 'لديك $count $_temp0.';
  }

  @override
  String get createFirstGoal => 'أنشئ هدفك الأول وابدأ في بناء مستقبلك!';

  @override
  String completedSummary(int completed, int percent) {
    return '$completed مكتمل • متوسط التقدّم $percent%';
  }

  @override
  String completedSummaryNoAverage(int completed) {
    return '$completed مكتمل • لسه مفيش متوسط';
  }

  @override
  String get selectGoalToView => 'اختر هدفًا لعرض تفاصيله.';

  @override
  String get noActionPlannedToday => 'لا توجد مهمة مخططة لليوم.';

  @override
  String get frequency => 'التكرار';

  @override
  String get forecastedCompletion => 'الإكمال المتوقع';

  @override
  String get noDescriptionProvided => 'لا يوجد وصف.';

  @override
  String get goalTitleLabel => 'عنوان الهدف';

  @override
  String get hintGoalTitle => 'أدخل عنوان الهدف';

  @override
  String get hintNotes => 'أضف ملاحظات أو وصفًا لهدفك';

  @override
  String get hintCategory => 'دراسة، صحة، عمل...';

  @override
  String endsDate(String date) {
    return 'ينتهي: $date';
  }

  @override
  String deadlineDate(String date) {
    return 'الموعد النهائي: $date';
  }

  @override
  String get goalAddedSuccess => 'تمت إضافة الهدف بنجاح';

  @override
  String get goalUpdatedSuccess => 'تم تحديث الهدف بنجاح';

  @override
  String deleteGoalMessage(String title) {
    return 'سيتم حذف \"$title\" نهائيًا.';
  }

  @override
  String currentUnit(String unit) {
    return 'القيمة الحالية: $unit';
  }

  @override
  String get hintEnterProgress => 'أدخل التقدّم';

  @override
  String get enterValueZeroOrMore => 'أدخل قيمة صفر أو أكبر';

  @override
  String cannotExceedTarget(String target) {
    return 'لا يمكن أن تتجاوز الهدف ($target)';
  }

  @override
  String get enterTargetValue => 'أدخل القيمة المستهدفة';

  @override
  String get hintUnit => 'دروس، صفحات، كتب...';

  @override
  String get splitUnitsLabel => 'كل وحدة لوحدها';

  @override
  String get enterCurrentValue => 'أدخل القيمة الحالية';

  @override
  String mustBePositive(String label) {
    return 'يجب أن تكون $label أكبر من صفر';
  }

  @override
  String labelCannotBeNegative(String label) {
    return 'لا يمكن أن تكون $label سالبة';
  }

  @override
  String get currentExceedsTarget => 'لا يمكن أن تتجاوز القيمة الحالية القيمة المستهدفة';

  @override
  String get goalCompletedTitle => 'الهدف اكتمل 🎉';

  @override
  String goalCompletedMessage(String goal) {
    return 'خلّصت «$goal». تحب تسيبه مكتمل، ولا تؤرشفه، ولا تحذفه؟';
  }

  @override
  String get goalCompletedKeep => 'سيبه مكتمل';

  @override
  String goalCompletedDeleteConfirm(String goal) {
    return 'تحذف «$goal» نهائيًا؟ سجله وإنجازاته هيتحذفوا.';
  }

  @override
  String mustBeZeroOrMore(String label) {
    return 'يجب أن تكون $label صفرًا أو أكبر';
  }

  @override
  String exportSavedTo(String path) {
    return 'تم حفظ نسختك الاحتياطية في:\n$path\n\nيمكنك أيضًا نسخ نص النسخة الاحتياطية والاحتفاظ به في مكان آمن.';
  }

  @override
  String exportFailed(String error) {
    return 'فشل التصدير: $error';
  }

  @override
  String get importMergeExplanation => 'تتم إضافة الأهداف من النسخة الاحتياطية إلى بياناتك.\n\nإذا كان هدف في النسخة الاحتياطية له نفس معرّف هدف موجود، فسيتم استبدال الهدف الموجود ومهامه بنسخة النسخة الاحتياطية. الأهداف غير الموجودة في النسخة الاحتياطية تبقى كما هي.';

  @override
  String get couldNotReadFile => 'تعذّرت قراءة الملف المحدد.';

  @override
  String importFailed(String error) {
    return 'فشل الاستيراد: $error';
  }

  @override
  String importedCounts(int goals, int actions) {
    return 'تم استيراد $goals من الأهداف و$actions من المهام.';
  }

  @override
  String get last14Days => 'آخر 14 يومًا';

  @override
  String get planned => 'مخطط';

  @override
  String get todaysActions => 'مهام اليوم';

  @override
  String get chooseBackupLocation => 'اختار مكان حفظ النسخة الاحتياطية';

  @override
  String get backupSavedToChosenLocation => 'تم حفظ ملف النسخة الاحتياطية في المكان اللي اخترته. احتفظ بيه خارج التطبيق، مثلاً في التنزيلات.';

  @override
  String get importBackupText => 'استيراد نسخة من النص';

  @override
  String get pasteBackupHint => 'الصق نص النسخة الاحتياطية كامل اللي نسخته من التطبيق القديم.';

  @override
  String get continueLabel => 'متابعة';

  @override
  String get historyUnitLocked => 'اعمل هدف جديد لتغيير النوع أو الوحدة أو مدة الجلسة بعد تسجيل إنجاز. سجلّك اتحتفظ بيه.';

  @override
  String get planningLimits => 'الخطة بتوزّع الشغل على أيام التقويم، ومش بتعرف قدرتك اليومية. لو المعدل مش واقعي، مدّد الموعد أو قلّل الهدف.';

  @override
  String get reminderCaveat => 'المفتاح بيحفظ اختيارك، مش تأكيد وصول التذكير. راجع إذن الإشعارات وإعدادات البطارية على موبايلك.';

  @override
  String get legacyRecurrence => 'جدول قديم: المواعيد محفوظة. تعديل العدد أو الفترة ينقله لمعنى عدد المرات الصحيح.';

  @override
  String get progressNeedsReview => 'التقدم محتاج مراجعة لأن القيم القديمة غير متسقة. الأصل محفوظ في أرشيف الاستعادة والتصدير. ادخل الإجمالي الصحيح من تحديث التقدم؛ مفيش رقم حقيقي اتستنتج تلقائيًا.';

  @override
  String get needsReview => 'محتاج مراجعة';

  @override
  String get rescheduledWork => 'الشغل الكمي الفائت داخل في الخطة الجديدة. مهامه القديمة محفوظة كسجل أعيدت جدولته، ومش بتتحسب مرة تانية.';

  @override
  String get legacyCreditUnknown => 'المهمة القديمة دي مفيش لها سجل احتساب موثوق. أكّد الإجمالي الصحيح من تحديث التقدم الأول، وبعدها تقدر تتراجع لو محتاج.';

  @override
  String get planChanged => 'الخطة اتغيّرت. حدّث البيانات قبل تسجيل المهمة دي.';

  @override
  String get adherenceToDate => 'الالتزام حتى الأيام السابقة';

  @override
  String get mixedProgressNote => 'نسبة العادات هي الالتزام حتى الأيام السابقة. لو مفيش أيام مستحقة لسه، مفيش جلسات فائتة.';

  @override
  String get oldCreditNote => 'الإجماليات القديمة اللي داخل الحدود اتحتفظ بيها، مش اتراجعت كحقيقة مستقلة. إلغاء إنجاز قديم من غير سجل احتساب يحتاج تأكيد الإجمالي الأول.';

  @override
  String get recurringScheduleNote => 'المرات متوزعة بالتساوي داخل الفترة المختارة، حتى آخر فترة لو أقصر. ممكن أكتر من مرة في نفس اليوم. عدّل العدد أو الفترة لتغيير الخطة.';

  @override
  String get goalNotActive => 'الهدف مش نشط. سجله محفوظ، لكن تسجيل إنجاز جديد متوقف.';

  @override
  String get reminderUnchecked => 'لم يتم التحقق في الجلسة دي.';

  @override
  String get reminderOff => 'التذكير متوقف.';

  @override
  String get reminderScheduled => 'تذكير الأهداف مفعّل';

  @override
  String get reminderDenied => 'إذن الإشعارات مرفوض. فعّله من إعدادات الموبايل واضغط تحقق من جديد.';

  @override
  String get reminderFailed => 'تعذر جدولة التذكير أو إلغاؤه. راجع إعدادات الموبايل وحاول تاني.';

  @override
  String get reminderUnavailable => 'الإشعارات غير متاحة على الجهاز ده.';

  @override
  String get reminderRecheck => 'تحقق من التذكير من جديد';

  @override
  String get forecastCaveat => 'ده تقدير من إجمالي التقدم على الأيام منذ البداية. التقدم الابتدائي أو اليدوي ممكن يغيّره؛ مش توقع لقدرتك المستقبلية.';

  @override
  String get planningOptions => 'حدود التخطيط الاختيارية';

  @override
  String get planningOptionsHelp => 'اختار الأيام المتاحة. بدون اختيار، كل الأيام متاحة. الإعداد اختياري ولا يغيّر الخطط القديمة إلا بعد حفظه.';

  @override
  String get dailyCap => 'أقصى وحدات في اليوم المتاح';

  @override
  String get dailyCapHint => 'اتركه فارغًا أو اكتب 0 بدون حد';

  @override
  String get capacityScope => 'الحد للهدف ده، مش مجموع حمل كل أهدافك. مفيش هدف بياخد وقت من غيره تلقائيًا. لو الخطة مش بتسع، مدّد الموعد أو قلل الهدف أو غيّر الحد بنفسك.';

  @override
  String get planInfeasible => 'الأيام المختارة مش مناسبة للخطة. اختار أيام تانية أو مدّد الموعد.';

  @override
  String get mon => 'الاثنين';

  @override
  String get tue => 'الثلاثاء';

  @override
  String get wed => 'الأربعاء';

  @override
  String get thu => 'الخميس';

  @override
  String get fri => 'الجمعة';

  @override
  String get sat => 'السبت';

  @override
  String get sun => 'الأحد';

  @override
  String get dailyCapShort => 'الحد اليومي';

  @override
  String get planCannotFit => 'الخطة مش بتسع';

  @override
  String get planRecoveryHelp => 'اختار تعديل مقترح أو غيّر الحدود بنفسك. النموذج هيتغير باختيارك فقط. راجعه واحفظ من جديد؛ مفيش حاجة هتتحفظ دلوقتي.';

  @override
  String get useSuggestedDeadline => 'استخدم أقرب موعد يسع الشغل';

  @override
  String get useSmallerTarget => 'استخدم هدف يسع المدة';

  @override
  String get editLimits => 'كمّل تعديل الأيام أو الحدود';

  @override
  String get minutesPerUnit => 'دقائق لكل وحدة';

  @override
  String get estimateHint => 'اختياري، من تقديرك أنت';

  @override
  String get manualPriority => 'رقم الأولوية اليدوي';

  @override
  String get priorityHint => 'الأصغر أولًا؛ صفر هو الافتراضي';

  @override
  String get dailyTimeBudget => 'الدقائق المتاحة يوميًا';

  @override
  String get minutesBudgetHelp => 'دقائق صحيحة، فارغ أو 0 لإلغاء الحد';

  @override
  String get workloadTitle => 'وقت اليوم والأولويات';

  @override
  String get knownTime => 'الوقت المخطط النهارده';

  @override
  String get movedToLaterTime => 'اتنقل لبعدين';

  @override
  String get minutesLabel => 'دقيقة';

  @override
  String get budgetUnset => 'لم تحدد ميزانية وقت يومية.';

  @override
  String get budgetConflict => 'الشغل المعروف أكبر من وقتك المتاح. راجع الأقل أولوية وعدّل موعده أو هدفه أو حدوده بنفسك.';

  @override
  String get unestimatedGoals => 'أهداف بدون تقدير وقت';

  @override
  String get workloadHelp => 'دي تقديراتك أنت. الشغل مجهول الوقت مش صفر. الأولوية بترتب العرض، مش بتلغي أو تنقل مهام. الميزانية والتقديرات مش بتغيّر أهدافك أو مواعيدك.';

  @override
  String get editTimeBudget => 'حدد أو امسح وقتك اليومي';

  @override
  String get optionalField => 'اختياري';

  @override
  String get lessThanOne => 'أقل من ١';

  @override
  String get estimateHelp => 'للكمي: دقائق لكل وحدة. للعادة بدون مدة: دقائق لكل جلسة. العادة ذات المدة تستخدم دقائقها المحددة. دي تقديراتك، مش قياس فعلي.';

  @override
  String get undoSkip => 'تراجع عن التخطي';

  @override
  String get skipSaved => 'تم التخطي. الكمية المتبقية لسه في خطتك.';

  @override
  String get skipUndone => 'تم التراجع وإعادة حساب الخطة. أي تمديد وافقت عليه للموعد بيبقى زي ما هو.';

  @override
  String get skipExtendTitle => 'محتاج أيام إضافية';

  @override
  String skipExtendMessage(String date) {
    return 'الشغل المتبقي مش هيلحق الموعد الحالي. نمد الموعد إلى $date ونعيد توزيع الخطة؟ الهدف والإنجاز الفعلي مش هيتغيروا. التراجع عن التخطي مش هيرجع الموعد القديم.';
  }

  @override
  String get skipExtendConfirm => 'مد الموعد وكمل';

  @override
  String get skipPlanHelp => 'الشغل اللي بتتخطاه بيتنقل ليوم تاني. العادات بتتخطى المرة دي بس.';

  @override
  String get skippedActions => 'الإجراءات المتخطاة';

  @override
  String budgetFitOk(String total, String budget) {
    return 'بعد الحفظ، النهاردة فيه حوالي $total دقيقة شغل معروف، جوه وقتك المتاح ($budget دقيقة).';
  }

  @override
  String budgetFitOver(String total, String budget) {
    return 'بعد الحفظ، النهاردة فيه حوالي $total دقيقة شغل معروف، أكتر من وقتك المتاح ($budget دقيقة). قلل الحد أو مدّد الموعد أو راجع الأولويات.';
  }

  @override
  String get postponeLowPriority => 'انقل الأقل أولوية لبكرة';

  @override
  String get postponeWorking => 'بيتحول...';

  @override
  String postponeDone(String goals) {
    return 'اتنقلت تبدأ من بكرة: $goals';
  }

  @override
  String get postponeNone => 'مفيش هدف كمي يتنقل. العادات بتفضل في أيامها؛ عدّل موعد أو ميزانيتك بنفسك.';

  @override
  String get priorityScheduling => 'الجدولة بالأولوية والوقت';

  @override
  String scheduleConflict(String goal, String minutes, String competing) {
    return '$goal: حوالي $minutes دقيقة مش لاقية مكان قبل الموعد النهائي. بتتنافس مع: $competing';
  }

  @override
  String scheduleConflictNoCompetitors(String goal, String minutes) {
    return '$goal: حوالي $minutes دقيقة مش لاقية مكان قبل الموعد النهائي.';
  }

  @override
  String get goalDoesNotFitTitle => 'الهدف ده مبقاش ممكن';

  @override
  String goalDoesNotFitBody(String amount, String unit, String cap) {
    return 'الباقي برّه الخطة ($unit): $amount. بحد $cap في اليوم مش داخل قبل الموعد النهائي. قائمة النهارده اتملت لحد حدك اليومي. اختار حل من تحت.';
  }

  @override
  String get goalDoesNotFitBadge => 'مش ممكن';

  @override
  String extendDeadlineTo(String date) {
    return 'مدد الموعد لـ $date';
  }

  @override
  String raiseLimitTo(String amount) {
    return 'ارفع الحد اليومي لـ $amount';
  }

  @override
  String get goalFixApplied => 'الخطة اتحدثت';

  @override
  String movedOffTodayNote(String unit, String amount) {
    return 'اتنقل من النهارده ($unit): $amount. اتعاد تخطيطه على الأيام الجاية.';
  }
}
