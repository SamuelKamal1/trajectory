import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en')
  ];

  /// No description provided for @goalsOperationError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t complete that. Try again.'**
  String get goalsOperationError;

  /// No description provided for @dismissNotice.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismissNotice;

  /// No description provided for @quantityPlanInfeasible.
  ///
  /// In en, this message translates to:
  /// **'Work won\'t finish by the deadline. Add more days, raise the daily limit, or extend the deadline.'**
  String get quantityPlanInfeasible;

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Trajectory'**
  String get appTitle;

  /// No description provided for @onboardingWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Trajectory'**
  String get onboardingWelcomeTitle;

  /// No description provided for @onboardingTrackTitle.
  ///
  /// In en, this message translates to:
  /// **'Track Your Progress'**
  String get onboardingTrackTitle;

  /// No description provided for @onboardingAchieveTitle.
  ///
  /// In en, this message translates to:
  /// **'Achieve Your Goals'**
  String get onboardingAchieveTitle;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @scheduleExpiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Deadline passed'**
  String get scheduleExpiredTitle;

  /// No description provided for @scheduleExpiredLine.
  ///
  /// In en, this message translates to:
  /// **'{goal}: {amount} left'**
  String scheduleExpiredLine(String goal, String amount);

  /// No description provided for @scheduleExpiredFooter.
  ///
  /// In en, this message translates to:
  /// **'Extend the deadline to make a new plan, or update your progress if you have finished.'**
  String get scheduleExpiredFooter;

  /// No description provided for @scheduleUncoveredTitle.
  ///
  /// In en, this message translates to:
  /// **'Plan needs attention'**
  String get scheduleUncoveredTitle;

  /// No description provided for @scheduleUncoveredLine.
  ///
  /// In en, this message translates to:
  /// **'{goal}: the current plan cannot fit all remaining work before the deadline.'**
  String scheduleUncoveredLine(String goal);

  /// No description provided for @scheduleUncoveredFooter.
  ///
  /// In en, this message translates to:
  /// **'Review the deadline, daily limit or time budget.'**
  String get scheduleUncoveredFooter;

  /// No description provided for @behindScheduleTitle.
  ///
  /// In en, this message translates to:
  /// **'Behind schedule'**
  String get behindScheduleTitle;

  /// No description provided for @behindScheduleLine.
  ///
  /// In en, this message translates to:
  /// **'{goal}: {amount} should have been done by today'**
  String behindScheduleLine(String goal, String amount);

  /// No description provided for @behindScheduleFooter.
  ///
  /// In en, this message translates to:
  /// **'They are already spread over the remaining days, so finishing today\'s plan keeps you on track.'**
  String get behindScheduleFooter;

  /// No description provided for @welcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get welcome;

  /// No description provided for @welcomeTagline.
  ///
  /// In en, this message translates to:
  /// **'Ready To Make Some Progress?'**
  String get welcomeTagline;

  /// No description provided for @todayPrefix.
  ///
  /// In en, this message translates to:
  /// **'Today, '**
  String get todayPrefix;

  /// No description provided for @overallProgress.
  ///
  /// In en, this message translates to:
  /// **'Overall Progress'**
  String get overallProgress;

  /// No description provided for @onTrack.
  ///
  /// In en, this message translates to:
  /// **'On Track'**
  String get onTrack;

  /// No description provided for @atRisk.
  ///
  /// In en, this message translates to:
  /// **'At Risk'**
  String get atRisk;

  /// No description provided for @offTrack.
  ///
  /// In en, this message translates to:
  /// **'Off Track'**
  String get offTrack;

  /// No description provided for @onTrackLower.
  ///
  /// In en, this message translates to:
  /// **'On track'**
  String get onTrackLower;

  /// No description provided for @atRiskLower.
  ///
  /// In en, this message translates to:
  /// **'At risk'**
  String get atRiskLower;

  /// No description provided for @offTrackLower.
  ///
  /// In en, this message translates to:
  /// **'Off track'**
  String get offTrackLower;

  /// No description provided for @activeGoals.
  ///
  /// In en, this message translates to:
  /// **'Active Goals'**
  String get activeGoals;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See All'**
  String get seeAll;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navGoals.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get navGoals;

  /// No description provided for @navDailyActions.
  ///
  /// In en, this message translates to:
  /// **'Daily Actions'**
  String get navDailyActions;

  /// No description provided for @actionsSummary.
  ///
  /// In en, this message translates to:
  /// **'{completed} of {total} complete'**
  String actionsSummary(int completed, int total);

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @overdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get overdue;

  /// No description provided for @noActionsToday.
  ///
  /// In en, this message translates to:
  /// **'No actions planned for today.'**
  String get noActionsToday;

  /// No description provided for @noActiveGoals.
  ///
  /// In en, this message translates to:
  /// **'No active goals yet.'**
  String get noActiveGoals;

  /// No description provided for @noGoalsMatchFilter.
  ///
  /// In en, this message translates to:
  /// **'No goals match this filter.'**
  String get noGoalsMatchFilter;

  /// No description provided for @showOlderOverdue.
  ///
  /// In en, this message translates to:
  /// **'Show older overdue actions'**
  String get showOlderOverdue;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @addGoal.
  ///
  /// In en, this message translates to:
  /// **'Add Goal'**
  String get addGoal;

  /// No description provided for @editGoal.
  ///
  /// In en, this message translates to:
  /// **'Edit Goal'**
  String get editGoal;

  /// No description provided for @deleteGoal.
  ///
  /// In en, this message translates to:
  /// **'Delete Goal'**
  String get deleteGoal;

  /// No description provided for @deleteGoalConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete goal?'**
  String get deleteGoalConfirm;

  /// No description provided for @discardGoal.
  ///
  /// In en, this message translates to:
  /// **'Discard Goal'**
  String get discardGoal;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get saveChanges;

  /// No description provided for @saveProgress.
  ///
  /// In en, this message translates to:
  /// **'Save Progress'**
  String get saveProgress;

  /// No description provided for @updateProgress.
  ///
  /// In en, this message translates to:
  /// **'Update progress'**
  String get updateProgress;

  /// No description provided for @skipAction.
  ///
  /// In en, this message translates to:
  /// **'Skip action'**
  String get skipAction;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @complete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get complete;

  /// No description provided for @completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// No description provided for @active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @progress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progress;

  /// No description provided for @target.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get target;

  /// No description provided for @currentProgress.
  ///
  /// In en, this message translates to:
  /// **'Current Progress'**
  String get currentProgress;

  /// No description provided for @targetValue.
  ///
  /// In en, this message translates to:
  /// **'Target Value'**
  String get targetValue;

  /// No description provided for @currentValue.
  ///
  /// In en, this message translates to:
  /// **'Current Value'**
  String get currentValue;

  /// No description provided for @unit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get unit;

  /// No description provided for @type.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get type;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @schedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get schedule;

  /// No description provided for @period.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get period;

  /// No description provided for @startDate.
  ///
  /// In en, this message translates to:
  /// **'Start Date'**
  String get startDate;

  /// No description provided for @deadline.
  ///
  /// In en, this message translates to:
  /// **'Deadline'**
  String get deadline;

  /// No description provided for @duration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get duration;

  /// No description provided for @durationMinutes.
  ///
  /// In en, this message translates to:
  /// **'Duration Minutes'**
  String get durationMinutes;

  /// No description provided for @occurrences.
  ///
  /// In en, this message translates to:
  /// **'Occurrences'**
  String get occurrences;

  /// No description provided for @notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notes;

  /// No description provided for @selectDate.
  ///
  /// In en, this message translates to:
  /// **'Select date'**
  String get selectDate;

  /// No description provided for @selectPeriod.
  ///
  /// In en, this message translates to:
  /// **'Select period'**
  String get selectPeriod;

  /// No description provided for @noEndDate.
  ///
  /// In en, this message translates to:
  /// **'No end date'**
  String get noEndDate;

  /// No description provided for @ongoing.
  ///
  /// In en, this message translates to:
  /// **'Ongoing'**
  String get ongoing;

  /// No description provided for @notSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get notSet;

  /// No description provided for @quantitative.
  ///
  /// In en, this message translates to:
  /// **'Quantitative'**
  String get quantitative;

  /// No description provided for @recurring.
  ///
  /// In en, this message translates to:
  /// **'Recurring'**
  String get recurring;

  /// No description provided for @habit.
  ///
  /// In en, this message translates to:
  /// **'Habit'**
  String get habit;

  /// No description provided for @quantityGoal.
  ///
  /// In en, this message translates to:
  /// **'Quantity Goal'**
  String get quantityGoal;

  /// No description provided for @recurringHabit.
  ///
  /// In en, this message translates to:
  /// **'Recurring Habit'**
  String get recurringHabit;

  /// No description provided for @daily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get daily;

  /// No description provided for @weekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get weekly;

  /// No description provided for @monthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get monthly;

  /// No description provided for @quantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get quantity;

  /// No description provided for @goalDetails.
  ///
  /// In en, this message translates to:
  /// **'Goal Details'**
  String get goalDetails;

  /// No description provided for @requiredDailyPace.
  ///
  /// In en, this message translates to:
  /// **'Required daily pace'**
  String get requiredDailyPace;

  /// No description provided for @completedDays.
  ///
  /// In en, this message translates to:
  /// **'Completed days'**
  String get completedDays;

  /// No description provided for @missedDays.
  ///
  /// In en, this message translates to:
  /// **'Missed days'**
  String get missedDays;

  /// No description provided for @notEnoughProgress.
  ///
  /// In en, this message translates to:
  /// **'Not enough progress yet'**
  String get notEnoughProgress;

  /// No description provided for @dangerZone.
  ///
  /// In en, this message translates to:
  /// **'Danger Zone'**
  String get dangerZone;

  /// No description provided for @exportData.
  ///
  /// In en, this message translates to:
  /// **'Export data'**
  String get exportData;

  /// No description provided for @importData.
  ///
  /// In en, this message translates to:
  /// **'Import data'**
  String get importData;

  /// No description provided for @backupExported.
  ///
  /// In en, this message translates to:
  /// **'Backup exported'**
  String get backupExported;

  /// No description provided for @copyBackup.
  ///
  /// In en, this message translates to:
  /// **'Copy backup'**
  String get copyBackup;

  /// No description provided for @importBackupConfirm.
  ///
  /// In en, this message translates to:
  /// **'Import backup?'**
  String get importBackupConfirm;

  /// No description provided for @chooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose file'**
  String get chooseFile;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @dailyReminder.
  ///
  /// In en, this message translates to:
  /// **'Daily reminder'**
  String get dailyReminder;

  /// No description provided for @dailyReminderTime.
  ///
  /// In en, this message translates to:
  /// **'Goal reminder hours'**
  String get dailyReminderTime;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @noGoalSelected.
  ///
  /// In en, this message translates to:
  /// **'No goal selected'**
  String get noGoalSelected;

  /// No description provided for @goalTitleEmpty.
  ///
  /// In en, this message translates to:
  /// **'Goal title cannot be empty'**
  String get goalTitleEmpty;

  /// No description provided for @itemTitleEmpty.
  ///
  /// In en, this message translates to:
  /// **'Item title cannot be empty'**
  String get itemTitleEmpty;

  /// No description provided for @targetMustBePositive.
  ///
  /// In en, this message translates to:
  /// **'Target value must be greater than zero'**
  String get targetMustBePositive;

  /// No description provided for @targetCannotBeNegative.
  ///
  /// In en, this message translates to:
  /// **'Target value cannot be negative'**
  String get targetCannotBeNegative;

  /// No description provided for @currentCannotBeNegative.
  ///
  /// In en, this message translates to:
  /// **'Current value cannot be negative'**
  String get currentCannotBeNegative;

  /// No description provided for @quantitativeRequiresUnit.
  ///
  /// In en, this message translates to:
  /// **'Quantitative goals require a unit'**
  String get quantitativeRequiresUnit;

  /// No description provided for @unitCannotBeEmpty.
  ///
  /// In en, this message translates to:
  /// **'Unit cannot be empty'**
  String get unitCannotBeEmpty;

  /// No description provided for @startDateRequired.
  ///
  /// In en, this message translates to:
  /// **'A start date is required'**
  String get startDateRequired;

  /// No description provided for @deadlineBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'Deadline cannot be before the start date'**
  String get deadlineBeforeStart;

  /// No description provided for @recurringRequiresEndDate.
  ///
  /// In en, this message translates to:
  /// **'Recurring goals require an end date'**
  String get recurringRequiresEndDate;

  /// No description provided for @durationMustBePositive.
  ///
  /// In en, this message translates to:
  /// **'Duration must be greater than zero'**
  String get durationMustBePositive;

  /// No description provided for @periodRequired.
  ///
  /// In en, this message translates to:
  /// **'Period is required'**
  String get periodRequired;

  /// No description provided for @actionIdEmpty.
  ///
  /// In en, this message translates to:
  /// **'Action id cannot be empty'**
  String get actionIdEmpty;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get languageSystem;

  /// No description provided for @forecastCompletion.
  ///
  /// In en, this message translates to:
  /// **'Estimated completion'**
  String get forecastCompletion;

  /// No description provided for @importMergeHint.
  ///
  /// In en, this message translates to:
  /// **'Goals are merged by id: a goal with the same id, and its actions, will be overwritten. Goals that are not in the backup stay untouched.'**
  String get importMergeHint;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get welcomeBack;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get getStarted;

  /// No description provided for @onboardingWelcomeDesc.
  ///
  /// In en, this message translates to:
  /// **'Your journey to success starts here.'**
  String get onboardingWelcomeDesc;

  /// No description provided for @onboardingTrackDesc.
  ///
  /// In en, this message translates to:
  /// **'Monitor your growth and achievements.'**
  String get onboardingTrackDesc;

  /// No description provided for @onboardingAchieveDesc.
  ///
  /// In en, this message translates to:
  /// **'Set targets and reach new heights.'**
  String get onboardingAchieveDesc;

  /// No description provided for @skipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get skipped;

  /// No description provided for @goalAction.
  ///
  /// In en, this message translates to:
  /// **'Goal action'**
  String get goalAction;

  /// No description provided for @hintOccurrences.
  ///
  /// In en, this message translates to:
  /// **'How many times in each period?'**
  String get hintOccurrences;

  /// No description provided for @hintDurationMinutes.
  ///
  /// In en, this message translates to:
  /// **'Enter duration in minutes'**
  String get hintDurationMinutes;

  /// No description provided for @endDate.
  ///
  /// In en, this message translates to:
  /// **'End Date'**
  String get endDate;

  /// No description provided for @wholeNumberError.
  ///
  /// In en, this message translates to:
  /// **'Value must be a whole number greater than zero'**
  String get wholeNumberError;

  /// No description provided for @goalType.
  ///
  /// In en, this message translates to:
  /// **'Goal Type'**
  String get goalType;

  /// No description provided for @quantitativeDesc.
  ///
  /// In en, this message translates to:
  /// **'Pages, lessons, books'**
  String get quantitativeDesc;

  /// No description provided for @recurringDesc.
  ///
  /// In en, this message translates to:
  /// **'Reading, exercise, habits'**
  String get recurringDesc;

  /// No description provided for @noGoalsYet.
  ///
  /// In en, this message translates to:
  /// **'No goals yet.'**
  String get noGoalsYet;

  /// No description provided for @activeGoalsCount.
  ///
  /// In en, this message translates to:
  /// **'You have {count} active {count, plural, =1{goal} other{goals}}.'**
  String activeGoalsCount(int count);

  /// No description provided for @createFirstGoal.
  ///
  /// In en, this message translates to:
  /// **'Create your first goal and start building your future!'**
  String get createFirstGoal;

  /// No description provided for @completedSummary.
  ///
  /// In en, this message translates to:
  /// **'{completed} completed • {percent}% average progress'**
  String completedSummary(int completed, int percent);

  /// No description provided for @completedSummaryNoAverage.
  ///
  /// In en, this message translates to:
  /// **'{completed} completed • no average yet'**
  String completedSummaryNoAverage(int completed);

  /// No description provided for @selectGoalToView.
  ///
  /// In en, this message translates to:
  /// **'Select a goal to view its details.'**
  String get selectGoalToView;

  /// No description provided for @noActionPlannedToday.
  ///
  /// In en, this message translates to:
  /// **'No action planned for today.'**
  String get noActionPlannedToday;

  /// No description provided for @frequency.
  ///
  /// In en, this message translates to:
  /// **'Frequency'**
  String get frequency;

  /// No description provided for @forecastedCompletion.
  ///
  /// In en, this message translates to:
  /// **'Forecasted completion'**
  String get forecastedCompletion;

  /// No description provided for @noDescriptionProvided.
  ///
  /// In en, this message translates to:
  /// **'No description provided.'**
  String get noDescriptionProvided;

  /// No description provided for @goalTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Goal Title'**
  String get goalTitleLabel;

  /// No description provided for @hintGoalTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter goal title'**
  String get hintGoalTitle;

  /// No description provided for @hintNotes.
  ///
  /// In en, this message translates to:
  /// **'Add any notes or description for your goal'**
  String get hintNotes;

  /// No description provided for @hintCategory.
  ///
  /// In en, this message translates to:
  /// **'Study, health, work...'**
  String get hintCategory;

  /// No description provided for @endsDate.
  ///
  /// In en, this message translates to:
  /// **'Ends: {date}'**
  String endsDate(String date);

  /// No description provided for @deadlineDate.
  ///
  /// In en, this message translates to:
  /// **'Deadline: {date}'**
  String deadlineDate(String date);

  /// No description provided for @goalAddedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Goal Added Successfully'**
  String get goalAddedSuccess;

  /// No description provided for @goalUpdatedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Goal Updated Successfully'**
  String get goalUpdatedSuccess;

  /// No description provided for @deleteGoalMessage.
  ///
  /// In en, this message translates to:
  /// **'This will permanently delete \"{title}\".'**
  String deleteGoalMessage(String title);

  /// No description provided for @currentUnit.
  ///
  /// In en, this message translates to:
  /// **'Current {unit}'**
  String currentUnit(String unit);

  /// No description provided for @hintEnterProgress.
  ///
  /// In en, this message translates to:
  /// **'Enter progress'**
  String get hintEnterProgress;

  /// No description provided for @enterValueZeroOrMore.
  ///
  /// In en, this message translates to:
  /// **'Enter a value of zero or greater'**
  String get enterValueZeroOrMore;

  /// No description provided for @cannotExceedTarget.
  ///
  /// In en, this message translates to:
  /// **'Cannot exceed the target ({target})'**
  String cannotExceedTarget(String target);

  /// No description provided for @enterTargetValue.
  ///
  /// In en, this message translates to:
  /// **'Enter target value'**
  String get enterTargetValue;

  /// No description provided for @hintUnit.
  ///
  /// In en, this message translates to:
  /// **'Lessons, pages, books...'**
  String get hintUnit;

  /// No description provided for @splitUnitsLabel.
  ///
  /// In en, this message translates to:
  /// **'Each unit separately'**
  String get splitUnitsLabel;

  /// No description provided for @enterCurrentValue.
  ///
  /// In en, this message translates to:
  /// **'Enter current value'**
  String get enterCurrentValue;

  /// No description provided for @mustBePositive.
  ///
  /// In en, this message translates to:
  /// **'{label} must be greater than zero'**
  String mustBePositive(String label);

  /// No description provided for @labelCannotBeNegative.
  ///
  /// In en, this message translates to:
  /// **'{label} cannot be negative'**
  String labelCannotBeNegative(String label);

  /// No description provided for @currentExceedsTarget.
  ///
  /// In en, this message translates to:
  /// **'Current value cannot exceed the target value'**
  String get currentExceedsTarget;

  /// No description provided for @goalCompletedTitle.
  ///
  /// In en, this message translates to:
  /// **'Goal completed'**
  String get goalCompletedTitle;

  /// No description provided for @goalCompletedMessage.
  ///
  /// In en, this message translates to:
  /// **'You finished {goal}. Keep it as done, archive it, or delete it?'**
  String goalCompletedMessage(String goal);

  /// No description provided for @goalCompletedKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep as done'**
  String get goalCompletedKeep;

  /// No description provided for @goalCompletedDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete {goal} permanently? Its history and records will be removed.'**
  String goalCompletedDeleteConfirm(String goal);

  /// No description provided for @mustBeZeroOrMore.
  ///
  /// In en, this message translates to:
  /// **'{label} must be zero or greater'**
  String mustBeZeroOrMore(String label);

  /// No description provided for @exportSavedTo.
  ///
  /// In en, this message translates to:
  /// **'Your backup was saved to:\n{path}\n\nYou can also copy the backup text and keep it somewhere safe.'**
  String exportSavedTo(String path);

  /// No description provided for @exportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed: {error}'**
  String exportFailed(String error);

  /// No description provided for @importMergeExplanation.
  ///
  /// In en, this message translates to:
  /// **'Goals from the backup are added to your data.\n\nIf a goal in the backup has the same id as an existing goal, the existing goal and its actions are overwritten by the backup version. Goals that are not in the backup stay untouched.'**
  String get importMergeExplanation;

  /// No description provided for @couldNotReadFile.
  ///
  /// In en, this message translates to:
  /// **'Could not read the selected file.'**
  String get couldNotReadFile;

  /// No description provided for @importFailed.
  ///
  /// In en, this message translates to:
  /// **'Import failed: {error}'**
  String importFailed(String error);

  /// No description provided for @importedCounts.
  ///
  /// In en, this message translates to:
  /// **'Imported {goals} goals and {actions} actions.'**
  String importedCounts(int goals, int actions);

  /// No description provided for @last14Days.
  ///
  /// In en, this message translates to:
  /// **'Last 14 days'**
  String get last14Days;

  /// No description provided for @planned.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get planned;

  /// No description provided for @todaysActions.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Actions'**
  String get todaysActions;

  /// No description provided for @chooseBackupLocation.
  ///
  /// In en, this message translates to:
  /// **'Choose where to save your backup'**
  String get chooseBackupLocation;

  /// No description provided for @backupSavedToChosenLocation.
  ///
  /// In en, this message translates to:
  /// **'The backup file was saved to the location you chose. Keep it outside this app, for example in Downloads.'**
  String get backupSavedToChosenLocation;

  /// No description provided for @importBackupText.
  ///
  /// In en, this message translates to:
  /// **'Import backup text'**
  String get importBackupText;

  /// No description provided for @pasteBackupHint.
  ///
  /// In en, this message translates to:
  /// **'Paste the full JSON text copied from your old app.'**
  String get pasteBackupHint;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @historyUnitLocked.
  ///
  /// In en, this message translates to:
  /// **'Create a new goal to change its type, unit or session duration after recorded work. Your history was kept.'**
  String get historyUnitLocked;

  /// No description provided for @planningLimits.
  ///
  /// In en, this message translates to:
  /// **'The plan splits work across calendar days. It does not know your daily capacity. If the pace is unrealistic, extend the deadline or lower the target.'**
  String get planningLimits;

  /// No description provided for @reminderCaveat.
  ///
  /// In en, this message translates to:
  /// **'This switch saves your preference, not delivery confirmation. Check notification permission and battery settings on your phone.'**
  String get reminderCaveat;

  /// No description provided for @legacyRecurrence.
  ///
  /// In en, this message translates to:
  /// **'Existing schedule: dates are preserved. Editing frequency or period switches to the corrected occurrence count.'**
  String get legacyRecurrence;

  /// No description provided for @progressNeedsReview.
  ///
  /// In en, this message translates to:
  /// **'Progress needs review. Earlier stored values are inconsistent. The originals are preserved in the recovery archive and export. Enter the correct total with Update progress; no total has been reconstructed.'**
  String get progressNeedsReview;

  /// No description provided for @needsReview.
  ///
  /// In en, this message translates to:
  /// **'Needs review'**
  String get needsReview;

  /// No description provided for @rescheduledWork.
  ///
  /// In en, this message translates to:
  /// **'Missed quantitative work is included in the new plan. Old tasks stay in history as rescheduled and cannot be credited again.'**
  String get rescheduledWork;

  /// No description provided for @legacyCreditUnknown.
  ///
  /// In en, this message translates to:
  /// **'This older completion has no reliable credit history. Use Update progress to confirm the correct total first, then undo if needed.'**
  String get legacyCreditUnknown;

  /// No description provided for @planChanged.
  ///
  /// In en, this message translates to:
  /// **'The plan changed. Refresh before recording this action.'**
  String get planChanged;

  /// No description provided for @adherenceToDate.
  ///
  /// In en, this message translates to:
  /// **'Adherence through previous days'**
  String get adherenceToDate;

  /// No description provided for @mixedProgressNote.
  ///
  /// In en, this message translates to:
  /// **'For habits, percentages show adherence through previous days. With no days due yet, there are no missed sessions.'**
  String get mixedProgressNote;

  /// No description provided for @oldCreditNote.
  ///
  /// In en, this message translates to:
  /// **'Earlier in-range totals were preserved, not independently verified. Old completions without credit history require a confirmed total before undo.'**
  String get oldCreditNote;

  /// No description provided for @recurringScheduleNote.
  ///
  /// In en, this message translates to:
  /// **'Occurrences are spread evenly within each selected period, including a shortened final period. Several occurrences can fall on the same day. Edit frequency or period to change the plan.'**
  String get recurringScheduleNote;

  /// No description provided for @goalNotActive.
  ///
  /// In en, this message translates to:
  /// **'This goal is not active. Its history is preserved, but new work cannot be recorded.'**
  String get goalNotActive;

  /// No description provided for @reminderUnchecked.
  ///
  /// In en, this message translates to:
  /// **'Not checked in this session.'**
  String get reminderUnchecked;

  /// No description provided for @reminderOff.
  ///
  /// In en, this message translates to:
  /// **'Reminder is off.'**
  String get reminderOff;

  /// No description provided for @reminderScheduled.
  ///
  /// In en, this message translates to:
  /// **'Goal reminders enabled'**
  String get reminderScheduled;

  /// No description provided for @reminderDenied.
  ///
  /// In en, this message translates to:
  /// **'Notification permission is denied. Allow it in phone settings, then check again.'**
  String get reminderDenied;

  /// No description provided for @reminderFailed.
  ///
  /// In en, this message translates to:
  /// **'The reminder could not be scheduled or canceled. Check phone settings and try again.'**
  String get reminderFailed;

  /// No description provided for @reminderUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Notifications are unavailable on this device.'**
  String get reminderUnavailable;

  /// No description provided for @reminderRecheck.
  ///
  /// In en, this message translates to:
  /// **'Check reminder again'**
  String get reminderRecheck;

  /// No description provided for @forecastCaveat.
  ///
  /// In en, this message translates to:
  /// **'Estimate from total progress divided by calendar days since start. Initial or manual progress can distort it; this is not a capacity prediction.'**
  String get forecastCaveat;

  /// No description provided for @planningOptions.
  ///
  /// In en, this message translates to:
  /// **'Optional planning limits'**
  String get planningOptions;

  /// No description provided for @planningOptionsHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose available days. No selection keeps all days. Existing plans stay unchanged unless you save these options.'**
  String get planningOptionsHelp;

  /// No description provided for @dailyCap.
  ///
  /// In en, this message translates to:
  /// **'Maximum units per available day'**
  String get dailyCap;

  /// No description provided for @dailyCapHint.
  ///
  /// In en, this message translates to:
  /// **'Leave blank or 0 for no limit'**
  String get dailyCapHint;

  /// No description provided for @capacityScope.
  ///
  /// In en, this message translates to:
  /// **'This limit belongs to this goal, not your combined workload. No goal takes time from another automatically. If the plan cannot fit, extend its deadline, lower its target, or edit the limit yourself.'**
  String get capacityScope;

  /// No description provided for @planInfeasible.
  ///
  /// In en, this message translates to:
  /// **'The selected days don\'t fit this plan. Choose other days or extend the end date.'**
  String get planInfeasible;

  /// No description provided for @mon.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get mon;

  /// No description provided for @tue.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get tue;

  /// No description provided for @wed.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get wed;

  /// No description provided for @thu.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get thu;

  /// No description provided for @fri.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get fri;

  /// No description provided for @sat.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get sat;

  /// No description provided for @sun.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get sun;

  /// No description provided for @dailyCapShort.
  ///
  /// In en, this message translates to:
  /// **'Daily limit'**
  String get dailyCapShort;

  /// No description provided for @planCannotFit.
  ///
  /// In en, this message translates to:
  /// **'This plan does not fit'**
  String get planCannotFit;

  /// No description provided for @planRecoveryHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose a suggested change or edit the limits yourself. The form will change only after you choose. Review it and save again; nothing is saved now.'**
  String get planRecoveryHelp;

  /// No description provided for @useSuggestedDeadline.
  ///
  /// In en, this message translates to:
  /// **'Use earliest fitting deadline'**
  String get useSuggestedDeadline;

  /// No description provided for @useSmallerTarget.
  ///
  /// In en, this message translates to:
  /// **'Use target that fits'**
  String get useSmallerTarget;

  /// No description provided for @editLimits.
  ///
  /// In en, this message translates to:
  /// **'Keep editing days or limits'**
  String get editLimits;

  /// No description provided for @minutesPerUnit.
  ///
  /// In en, this message translates to:
  /// **'Minutes per unit'**
  String get minutesPerUnit;

  /// No description provided for @estimateHint.
  ///
  /// In en, this message translates to:
  /// **'Optional, from your own estimate'**
  String get estimateHint;

  /// No description provided for @manualPriority.
  ///
  /// In en, this message translates to:
  /// **'Manual priority number'**
  String get manualPriority;

  /// No description provided for @priorityHint.
  ///
  /// In en, this message translates to:
  /// **'Smaller number first; 0 is unset default'**
  String get priorityHint;

  /// No description provided for @dailyTimeBudget.
  ///
  /// In en, this message translates to:
  /// **'Daily available minutes'**
  String get dailyTimeBudget;

  /// No description provided for @minutesBudgetHelp.
  ///
  /// In en, this message translates to:
  /// **'Whole minutes; blank or 0 clears the limit'**
  String get minutesBudgetHelp;

  /// No description provided for @workloadTitle.
  ///
  /// In en, this message translates to:
  /// **'Today’s time and priorities'**
  String get workloadTitle;

  /// No description provided for @knownTime.
  ///
  /// In en, this message translates to:
  /// **'Planned time today'**
  String get knownTime;

  /// No description provided for @movedToLaterTime.
  ///
  /// In en, this message translates to:
  /// **'Moved to later'**
  String get movedToLaterTime;

  /// No description provided for @minutesLabel.
  ///
  /// In en, this message translates to:
  /// **'minutes'**
  String get minutesLabel;

  /// No description provided for @budgetUnset.
  ///
  /// In en, this message translates to:
  /// **'No daily time budget set.'**
  String get budgetUnset;

  /// No description provided for @budgetConflict.
  ///
  /// In en, this message translates to:
  /// **'Known work exceeds your budget. Review lower-priority goals and explicitly change their deadline, target or limits.'**
  String get budgetConflict;

  /// No description provided for @unestimatedGoals.
  ///
  /// In en, this message translates to:
  /// **'Goals without time estimates'**
  String get unestimatedGoals;

  /// No description provided for @workloadHelp.
  ///
  /// In en, this message translates to:
  /// **'Your estimates only. Unknown work is not zero. Manual priority sorts work; it does not cancel or move it. Budget and estimates do not change targets or deadlines.'**
  String get workloadHelp;

  /// No description provided for @editTimeBudget.
  ///
  /// In en, this message translates to:
  /// **'Set or clear daily minutes'**
  String get editTimeBudget;

  /// No description provided for @optionalField.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get optionalField;

  /// No description provided for @lessThanOne.
  ///
  /// In en, this message translates to:
  /// **'Less than 1'**
  String get lessThanOne;

  /// No description provided for @estimateHelp.
  ///
  /// In en, this message translates to:
  /// **'For quantity: minutes per unit. For a habit without session duration: minutes per session. A habit with duration uses its own minutes. Estimates are yours, not measured.'**
  String get estimateHelp;

  /// No description provided for @undoSkip.
  ///
  /// In en, this message translates to:
  /// **'Undo skip'**
  String get undoSkip;

  /// No description provided for @skipSaved.
  ///
  /// In en, this message translates to:
  /// **'Action skipped. Remaining work stays in your plan.'**
  String get skipSaved;

  /// No description provided for @skipUndone.
  ///
  /// In en, this message translates to:
  /// **'Skip undone. Plan recalculated. Any confirmed deadline extension is kept.'**
  String get skipUndone;

  /// No description provided for @skipExtendTitle.
  ///
  /// In en, this message translates to:
  /// **'More days needed'**
  String get skipExtendTitle;

  /// No description provided for @skipExtendMessage.
  ///
  /// In en, this message translates to:
  /// **'The remaining work cannot fit before your deadline. Move the deadline to {date} and rebalance the plan? Your target and completed progress stay unchanged. Undo skip will not shorten this confirmed deadline.'**
  String skipExtendMessage(String date);

  /// No description provided for @skipExtendConfirm.
  ///
  /// In en, this message translates to:
  /// **'Extend and continue'**
  String get skipExtendConfirm;

  /// No description provided for @skipPlanHelp.
  ///
  /// In en, this message translates to:
  /// **'Skipped work moves to another day. Habits skip only this occurrence.'**
  String get skipPlanHelp;

  /// No description provided for @skippedActions.
  ///
  /// In en, this message translates to:
  /// **'Skipped actions'**
  String get skippedActions;

  /// No description provided for @budgetFitOk.
  ///
  /// In en, this message translates to:
  /// **'After saving, today has about {total} minutes of known work, within your available time ({budget} minutes).'**
  String budgetFitOk(String total, String budget);

  /// No description provided for @budgetFitOver.
  ///
  /// In en, this message translates to:
  /// **'After saving, today has about {total} minutes of known work, over your available time ({budget} minutes). Lower the cap, extend the deadline, or review priorities.'**
  String budgetFitOver(String total, String budget);

  /// No description provided for @postponeLowPriority.
  ///
  /// In en, this message translates to:
  /// **'Move lowest-priority goals to tomorrow'**
  String get postponeLowPriority;

  /// No description provided for @postponeWorking.
  ///
  /// In en, this message translates to:
  /// **'Moving...'**
  String get postponeWorking;

  /// No description provided for @postponeDone.
  ///
  /// In en, this message translates to:
  /// **'Moved to start tomorrow: {goals}'**
  String postponeDone(String goals);

  /// No description provided for @postponeNone.
  ///
  /// In en, this message translates to:
  /// **'No countable goal left to move. Habits keep their days; adjust a deadline or your budget yourself.'**
  String get postponeNone;

  /// No description provided for @priorityScheduling.
  ///
  /// In en, this message translates to:
  /// **'Priority time scheduling'**
  String get priorityScheduling;

  /// No description provided for @scheduleConflict.
  ///
  /// In en, this message translates to:
  /// **'{goal}: about {minutes} min no longer fits before the deadline. Competing: {competing}'**
  String scheduleConflict(String goal, String minutes, String competing);

  /// No description provided for @scheduleConflictNoCompetitors.
  ///
  /// In en, this message translates to:
  /// **'{goal}: about {minutes} min no longer fits before the deadline.'**
  String scheduleConflictNoCompetitors(String goal, String minutes);

  /// No description provided for @goalDoesNotFitTitle.
  ///
  /// In en, this message translates to:
  /// **'This goal no longer fits'**
  String get goalDoesNotFitTitle;

  /// No description provided for @goalDoesNotFitBody.
  ///
  /// In en, this message translates to:
  /// **'Left over ({unit}): {amount}. At {cap} per day it does not fit before the deadline. Today\'s list is filled up to your daily limit. Pick a fix below.'**
  String goalDoesNotFitBody(String amount, String unit, String cap);

  /// No description provided for @goalDoesNotFitBadge.
  ///
  /// In en, this message translates to:
  /// **'Does not fit'**
  String get goalDoesNotFitBadge;

  /// No description provided for @extendDeadlineTo.
  ///
  /// In en, this message translates to:
  /// **'Extend deadline to {date}'**
  String extendDeadlineTo(String date);

  /// No description provided for @raiseLimitTo.
  ///
  /// In en, this message translates to:
  /// **'Raise daily limit to {amount}'**
  String raiseLimitTo(String amount);

  /// No description provided for @goalFixApplied.
  ///
  /// In en, this message translates to:
  /// **'Plan updated'**
  String get goalFixApplied;

  /// No description provided for @movedOffTodayNote.
  ///
  /// In en, this message translates to:
  /// **'Moved off today ({unit}): {amount}. It was re-planned on the coming days.'**
  String movedOffTodayNote(String unit, String amount);
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {


  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar': return AppLocalizationsAr();
    case 'en': return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.'
  );
}
