// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get goalsOperationError => 'Couldn\'t complete that. Try again.';

  @override
  String get dismissNotice => 'Dismiss';

  @override
  String get quantityPlanInfeasible => 'Work won\'t finish by the deadline. Add more days, raise the daily limit, or extend the deadline.';

  @override
  String get appTitle => 'Trajectory';

  @override
  String get onboardingWelcomeTitle => 'Welcome to Trajectory';

  @override
  String get onboardingTrackTitle => 'Track Your Progress';

  @override
  String get onboardingAchieveTitle => 'Achieve Your Goals';

  @override
  String get next => 'Next';

  @override
  String get back => 'Back';

  @override
  String get scheduleExpiredTitle => 'Deadline passed';

  @override
  String scheduleExpiredLine(String goal, String amount) {
    return '$goal: $amount left';
  }

  @override
  String get scheduleExpiredFooter => 'Extend the deadline to make a new plan, or update your progress if you have finished.';

  @override
  String get scheduleUncoveredTitle => 'Plan needs attention';

  @override
  String scheduleUncoveredLine(String goal) {
    return '$goal: the current plan cannot fit all remaining work before the deadline.';
  }

  @override
  String get scheduleUncoveredFooter => 'Review the deadline, daily limit or time budget.';

  @override
  String get behindScheduleTitle => 'Behind schedule';

  @override
  String behindScheduleLine(String goal, String amount) {
    return '$goal: $amount should have been done by today';
  }

  @override
  String get behindScheduleFooter => 'They are already spread over the remaining days, so finishing today\'s plan keeps you on track.';

  @override
  String get welcome => 'Welcome';

  @override
  String get welcomeTagline => 'Ready To Make Some Progress?';

  @override
  String get todayPrefix => 'Today, ';

  @override
  String get overallProgress => 'Overall Progress';

  @override
  String get onTrack => 'On Track';

  @override
  String get atRisk => 'At Risk';

  @override
  String get offTrack => 'Off Track';

  @override
  String get onTrackLower => 'On track';

  @override
  String get atRiskLower => 'At risk';

  @override
  String get offTrackLower => 'Off track';

  @override
  String get activeGoals => 'Active Goals';

  @override
  String get seeAll => 'See All';

  @override
  String get navHome => 'Home';

  @override
  String get navGoals => 'Goals';

  @override
  String get navDailyActions => 'Daily Actions';

  @override
  String actionsSummary(int completed, int total) {
    return '$completed of $total complete';
  }

  @override
  String get navSettings => 'Settings';

  @override
  String get today => 'Today';

  @override
  String get overdue => 'Overdue';

  @override
  String get noActionsToday => 'No actions planned for today.';

  @override
  String get noActiveGoals => 'No active goals yet.';

  @override
  String get noGoalsMatchFilter => 'No goals match this filter.';

  @override
  String get showOlderOverdue => 'Show older overdue actions';

  @override
  String get retry => 'Retry';

  @override
  String get addGoal => 'Add Goal';

  @override
  String get editGoal => 'Edit Goal';

  @override
  String get deleteGoal => 'Delete Goal';

  @override
  String get deleteGoalConfirm => 'Delete goal?';

  @override
  String get discardGoal => 'Discard Goal';

  @override
  String get cancel => 'Cancel';

  @override
  String get done => 'Done';

  @override
  String get saveChanges => 'Save Changes';

  @override
  String get saveProgress => 'Save Progress';

  @override
  String get updateProgress => 'Update progress';

  @override
  String get skipAction => 'Skip action';

  @override
  String get undo => 'Undo';

  @override
  String get complete => 'Complete';

  @override
  String get completed => 'Completed';

  @override
  String get active => 'Active';

  @override
  String get status => 'Status';

  @override
  String get progress => 'Progress';

  @override
  String get target => 'Target';

  @override
  String get currentProgress => 'Current Progress';

  @override
  String get targetValue => 'Target Value';

  @override
  String get currentValue => 'Current Value';

  @override
  String get unit => 'Unit';

  @override
  String get type => 'Type';

  @override
  String get category => 'Category';

  @override
  String get schedule => 'Schedule';

  @override
  String get period => 'Period';

  @override
  String get startDate => 'Start Date';

  @override
  String get deadline => 'Deadline';

  @override
  String get duration => 'Duration';

  @override
  String get durationMinutes => 'Duration Minutes';

  @override
  String get occurrences => 'Occurrences';

  @override
  String get notes => 'Notes';

  @override
  String get selectDate => 'Select date';

  @override
  String get selectPeriod => 'Select period';

  @override
  String get noEndDate => 'No end date';

  @override
  String get ongoing => 'Ongoing';

  @override
  String get notSet => 'Not set';

  @override
  String get quantitative => 'Quantitative';

  @override
  String get recurring => 'Recurring';

  @override
  String get habit => 'Habit';

  @override
  String get quantityGoal => 'Quantity Goal';

  @override
  String get recurringHabit => 'Recurring Habit';

  @override
  String get daily => 'Daily';

  @override
  String get weekly => 'Weekly';

  @override
  String get monthly => 'Monthly';

  @override
  String get quantity => 'Quantity';

  @override
  String get goalDetails => 'Goal Details';

  @override
  String get requiredDailyPace => 'Required daily pace';

  @override
  String get completedDays => 'Completed days';

  @override
  String get missedDays => 'Missed days';

  @override
  String get notEnoughProgress => 'Not enough progress yet';

  @override
  String get dangerZone => 'Danger Zone';

  @override
  String get exportData => 'Export data';

  @override
  String get importData => 'Import data';

  @override
  String get backupExported => 'Backup exported';

  @override
  String get copyBackup => 'Copy backup';

  @override
  String get importBackupConfirm => 'Import backup?';

  @override
  String get chooseFile => 'Choose file';

  @override
  String get notifications => 'Notifications';

  @override
  String get dailyReminder => 'Daily reminder';

  @override
  String get dailyReminderTime => 'Goal reminder hours';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'System default';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get noGoalSelected => 'No goal selected';

  @override
  String get goalTitleEmpty => 'Goal title cannot be empty';

  @override
  String get itemTitleEmpty => 'Item title cannot be empty';

  @override
  String get targetMustBePositive => 'Target value must be greater than zero';

  @override
  String get targetCannotBeNegative => 'Target value cannot be negative';

  @override
  String get currentCannotBeNegative => 'Current value cannot be negative';

  @override
  String get quantitativeRequiresUnit => 'Quantitative goals require a unit';

  @override
  String get unitCannotBeEmpty => 'Unit cannot be empty';

  @override
  String get startDateRequired => 'A start date is required';

  @override
  String get deadlineBeforeStart => 'Deadline cannot be before the start date';

  @override
  String get recurringRequiresEndDate => 'Recurring goals require an end date';

  @override
  String get durationMustBePositive => 'Duration must be greater than zero';

  @override
  String get periodRequired => 'Period is required';

  @override
  String get actionIdEmpty => 'Action id cannot be empty';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System default';

  @override
  String get forecastCompletion => 'Estimated completion';

  @override
  String get importMergeHint => 'Goals are merged by id: a goal with the same id, and its actions, will be overwritten. Goals that are not in the backup stay untouched.';

  @override
  String get filterAll => 'All';

  @override
  String get welcomeBack => 'Back';

  @override
  String get getStarted => 'Get Started';

  @override
  String get onboardingWelcomeDesc => 'Your journey to success starts here.';

  @override
  String get onboardingTrackDesc => 'Monitor your growth and achievements.';

  @override
  String get onboardingAchieveDesc => 'Set targets and reach new heights.';

  @override
  String get skipped => 'Skipped';

  @override
  String get goalAction => 'Goal action';

  @override
  String get hintOccurrences => 'How many times in each period?';

  @override
  String get hintDurationMinutes => 'Enter duration in minutes';

  @override
  String get endDate => 'End Date';

  @override
  String get wholeNumberError => 'Value must be a whole number greater than zero';

  @override
  String get goalType => 'Goal Type';

  @override
  String get quantitativeDesc => 'Pages, lessons, books';

  @override
  String get recurringDesc => 'Reading, exercise, habits';

  @override
  String get noGoalsYet => 'No goals yet.';

  @override
  String activeGoalsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'goals',
      one: 'goal',
    );
    return 'You have $count active $_temp0.';
  }

  @override
  String get createFirstGoal => 'Create your first goal and start building your future!';

  @override
  String completedSummary(int completed, int percent) {
    return '$completed completed • $percent% average progress';
  }

  @override
  String completedSummaryNoAverage(int completed) {
    return '$completed completed • no average yet';
  }

  @override
  String get selectGoalToView => 'Select a goal to view its details.';

  @override
  String get noActionPlannedToday => 'No action planned for today.';

  @override
  String get frequency => 'Frequency';

  @override
  String get forecastedCompletion => 'Forecasted completion';

  @override
  String get noDescriptionProvided => 'No description provided.';

  @override
  String get goalTitleLabel => 'Goal Title';

  @override
  String get hintGoalTitle => 'Enter goal title';

  @override
  String get hintNotes => 'Add any notes or description for your goal';

  @override
  String get hintCategory => 'Study, health, work...';

  @override
  String endsDate(String date) {
    return 'Ends: $date';
  }

  @override
  String deadlineDate(String date) {
    return 'Deadline: $date';
  }

  @override
  String get goalAddedSuccess => 'Goal Added Successfully';

  @override
  String get goalUpdatedSuccess => 'Goal Updated Successfully';

  @override
  String deleteGoalMessage(String title) {
    return 'This will permanently delete \"$title\".';
  }

  @override
  String currentUnit(String unit) {
    return 'Current $unit';
  }

  @override
  String get hintEnterProgress => 'Enter progress';

  @override
  String get enterValueZeroOrMore => 'Enter a value of zero or greater';

  @override
  String cannotExceedTarget(String target) {
    return 'Cannot exceed the target ($target)';
  }

  @override
  String get enterTargetValue => 'Enter target value';

  @override
  String get hintUnit => 'Lessons, pages, books...';

  @override
  String get splitUnitsLabel => 'Each unit separately';

  @override
  String get enterCurrentValue => 'Enter current value';

  @override
  String mustBePositive(String label) {
    return '$label must be greater than zero';
  }

  @override
  String labelCannotBeNegative(String label) {
    return '$label cannot be negative';
  }

  @override
  String get currentExceedsTarget => 'Current value cannot exceed the target value';

  @override
  String get goalCompletedTitle => 'Goal completed';

  @override
  String goalCompletedMessage(String goal) {
    return 'You finished $goal. Keep it as done, archive it, or delete it?';
  }

  @override
  String get goalCompletedKeep => 'Keep as done';

  @override
  String goalCompletedDeleteConfirm(String goal) {
    return 'Delete $goal permanently? Its history and records will be removed.';
  }

  @override
  String mustBeZeroOrMore(String label) {
    return '$label must be zero or greater';
  }

  @override
  String exportSavedTo(String path) {
    return 'Your backup was saved to:\n$path\n\nYou can also copy the backup text and keep it somewhere safe.';
  }

  @override
  String exportFailed(String error) {
    return 'Export failed: $error';
  }

  @override
  String get importMergeExplanation => 'Goals from the backup are added to your data.\n\nIf a goal in the backup has the same id as an existing goal, the existing goal and its actions are overwritten by the backup version. Goals that are not in the backup stay untouched.';

  @override
  String get couldNotReadFile => 'Could not read the selected file.';

  @override
  String importFailed(String error) {
    return 'Import failed: $error';
  }

  @override
  String importedCounts(int goals, int actions) {
    return 'Imported $goals goals and $actions actions.';
  }

  @override
  String get last14Days => 'Last 14 days';

  @override
  String get planned => 'Planned';

  @override
  String get todaysActions => 'Today\'s Actions';

  @override
  String get chooseBackupLocation => 'Choose where to save your backup';

  @override
  String get backupSavedToChosenLocation => 'The backup file was saved to the location you chose. Keep it outside this app, for example in Downloads.';

  @override
  String get importBackupText => 'Import backup text';

  @override
  String get pasteBackupHint => 'Paste the full JSON text copied from your old app.';

  @override
  String get continueLabel => 'Continue';

  @override
  String get historyUnitLocked => 'Create a new goal to change its type, unit or session duration after recorded work. Your history was kept.';

  @override
  String get planningLimits => 'The plan splits work across calendar days. It does not know your daily capacity. If the pace is unrealistic, extend the deadline or lower the target.';

  @override
  String get reminderCaveat => 'This switch saves your preference, not delivery confirmation. Check notification permission and battery settings on your phone.';

  @override
  String get legacyRecurrence => 'Existing schedule: dates are preserved. Editing frequency or period switches to the corrected occurrence count.';

  @override
  String get progressNeedsReview => 'Progress needs review. Earlier stored values are inconsistent. The originals are preserved in the recovery archive and export. Enter the correct total with Update progress; no total has been reconstructed.';

  @override
  String get needsReview => 'Needs review';

  @override
  String get rescheduledWork => 'Missed quantitative work is included in the new plan. Old tasks stay in history as rescheduled and cannot be credited again.';

  @override
  String get legacyCreditUnknown => 'This older completion has no reliable credit history. Use Update progress to confirm the correct total first, then undo if needed.';

  @override
  String get planChanged => 'The plan changed. Refresh before recording this action.';

  @override
  String get adherenceToDate => 'Adherence through previous days';

  @override
  String get mixedProgressNote => 'For habits, percentages show adherence through previous days. With no days due yet, there are no missed sessions.';

  @override
  String get oldCreditNote => 'Earlier in-range totals were preserved, not independently verified. Old completions without credit history require a confirmed total before undo.';

  @override
  String get recurringScheduleNote => 'Occurrences are spread evenly within each selected period, including a shortened final period. Several occurrences can fall on the same day. Edit frequency or period to change the plan.';

  @override
  String get goalNotActive => 'This goal is not active. Its history is preserved, but new work cannot be recorded.';

  @override
  String get reminderUnchecked => 'Not checked in this session.';

  @override
  String get reminderOff => 'Reminder is off.';

  @override
  String get reminderScheduled => 'Goal reminders enabled';

  @override
  String get reminderDenied => 'Notification permission is denied. Allow it in phone settings, then check again.';

  @override
  String get reminderFailed => 'The reminder could not be scheduled or canceled. Check phone settings and try again.';

  @override
  String get reminderUnavailable => 'Notifications are unavailable on this device.';

  @override
  String get reminderRecheck => 'Check reminder again';

  @override
  String get forecastCaveat => 'Estimate from total progress divided by calendar days since start. Initial or manual progress can distort it; this is not a capacity prediction.';

  @override
  String get planningOptions => 'Optional planning limits';

  @override
  String get planningOptionsHelp => 'Choose available days. No selection keeps all days. Existing plans stay unchanged unless you save these options.';

  @override
  String get dailyCap => 'Maximum units per available day';

  @override
  String get dailyCapHint => 'Leave blank or 0 for no limit';

  @override
  String get capacityScope => 'This limit belongs to this goal, not your combined workload. No goal takes time from another automatically. If the plan cannot fit, extend its deadline, lower its target, or edit the limit yourself.';

  @override
  String get planInfeasible => 'The selected days don\'t fit this plan. Choose other days or extend the end date.';

  @override
  String get mon => 'Mon';

  @override
  String get tue => 'Tue';

  @override
  String get wed => 'Wed';

  @override
  String get thu => 'Thu';

  @override
  String get fri => 'Fri';

  @override
  String get sat => 'Sat';

  @override
  String get sun => 'Sun';

  @override
  String get dailyCapShort => 'Daily limit';

  @override
  String get planCannotFit => 'This plan does not fit';

  @override
  String get planRecoveryHelp => 'Choose a suggested change or edit the limits yourself. The form will change only after you choose. Review it and save again; nothing is saved now.';

  @override
  String get useSuggestedDeadline => 'Use earliest fitting deadline';

  @override
  String get useSmallerTarget => 'Use target that fits';

  @override
  String get editLimits => 'Keep editing days or limits';

  @override
  String get minutesPerUnit => 'Minutes per unit';

  @override
  String get estimateHint => 'Optional, from your own estimate';

  @override
  String get manualPriority => 'Manual priority number';

  @override
  String get priorityHint => 'Smaller number first; 0 is unset default';

  @override
  String get dailyTimeBudget => 'Daily available minutes';

  @override
  String get minutesBudgetHelp => 'Whole minutes; blank or 0 clears the limit';

  @override
  String get workloadTitle => 'Today’s time and priorities';

  @override
  String get knownTime => 'Planned time today';

  @override
  String get movedToLaterTime => 'Moved to later';

  @override
  String get minutesLabel => 'minutes';

  @override
  String get budgetUnset => 'No daily time budget set.';

  @override
  String get budgetConflict => 'Known work exceeds your budget. Review lower-priority goals and explicitly change their deadline, target or limits.';

  @override
  String get unestimatedGoals => 'Goals without time estimates';

  @override
  String get workloadHelp => 'Your estimates only. Unknown work is not zero. Manual priority sorts work; it does not cancel or move it. Budget and estimates do not change targets or deadlines.';

  @override
  String get editTimeBudget => 'Set or clear daily minutes';

  @override
  String get optionalField => 'Optional';

  @override
  String get lessThanOne => 'Less than 1';

  @override
  String get estimateHelp => 'For quantity: minutes per unit. For a habit without session duration: minutes per session. A habit with duration uses its own minutes. Estimates are yours, not measured.';

  @override
  String get undoSkip => 'Undo skip';

  @override
  String get skipSaved => 'Action skipped. Remaining work stays in your plan.';

  @override
  String get skipUndone => 'Skip undone. Plan recalculated. Any confirmed deadline extension is kept.';

  @override
  String get skipExtendTitle => 'More days needed';

  @override
  String skipExtendMessage(String date) {
    return 'The remaining work cannot fit before your deadline. Move the deadline to $date and rebalance the plan? Your target and completed progress stay unchanged. Undo skip will not shorten this confirmed deadline.';
  }

  @override
  String get skipExtendConfirm => 'Extend and continue';

  @override
  String get skipPlanHelp => 'Skipped work moves to another day. Habits skip only this occurrence.';

  @override
  String get skippedActions => 'Skipped actions';

  @override
  String budgetFitOk(String total, String budget) {
    return 'After saving, today has about $total minutes of known work, within your available time ($budget minutes).';
  }

  @override
  String budgetFitOver(String total, String budget) {
    return 'After saving, today has about $total minutes of known work, over your available time ($budget minutes). Lower the cap, extend the deadline, or review priorities.';
  }

  @override
  String get postponeLowPriority => 'Move lowest-priority goals to tomorrow';

  @override
  String get postponeWorking => 'Moving...';

  @override
  String postponeDone(String goals) {
    return 'Moved to start tomorrow: $goals';
  }

  @override
  String get postponeNone => 'No countable goal left to move. Habits keep their days; adjust a deadline or your budget yourself.';

  @override
  String get priorityScheduling => 'Priority time scheduling';

  @override
  String scheduleConflict(String goal, String minutes, String competing) {
    return '$goal: about $minutes min no longer fits before the deadline. Competing: $competing';
  }

  @override
  String scheduleConflictNoCompetitors(String goal, String minutes) {
    return '$goal: about $minutes min no longer fits before the deadline.';
  }

  @override
  String get goalDoesNotFitTitle => 'This goal no longer fits';

  @override
  String goalDoesNotFitBody(String amount, String unit, String cap) {
    return 'Left over ($unit): $amount. At $cap per day it does not fit before the deadline. Today\'s list is filled up to your daily limit. Pick a fix below.';
  }

  @override
  String get goalDoesNotFitBadge => 'Does not fit';

  @override
  String extendDeadlineTo(String date) {
    return 'Extend deadline to $date';
  }

  @override
  String raiseLimitTo(String amount) {
    return 'Raise daily limit to $amount';
  }

  @override
  String get goalFixApplied => 'Plan updated';

  @override
  String movedOffTodayNote(String unit, String amount) {
    return 'Moved off today ($unit): $amount. It was re-planned on the coming days.';
  }
}
