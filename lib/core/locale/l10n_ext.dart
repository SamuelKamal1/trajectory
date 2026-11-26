import 'package:flutter/widgets.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/l10n/app_localizations_en.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_state.dart';
import 'package:trajectory/l10n/app_localizations.dart';

/// Shorthand so call sites read `context.l10n.welcome` instead of
/// `AppLocalizations.of(context)!.welcome`.
extension L10nX on BuildContext {
  /// The app's localizations. Falls back to the English bundle when the
  /// widget tree has no localization delegates (plain unit/widget test
  /// harnesses), so those harnesses keep working unchanged.
  AppLocalizations get l10n =>
      AppLocalizations.of(this) ?? AppLocalizationsEn();
}

/// Localized label for a goal's schedule status (the model keeps its
/// English getter for logic and tests; UI uses this).
String scheduleStatusLabel(BuildContext context, GoalScheduleStatus status) {
  final l10n = context.l10n;
  return switch (status) {
    GoalScheduleStatus.completed => l10n.completed,
    GoalScheduleStatus.onTrack => l10n.onTrackLower,
    GoalScheduleStatus.atRisk => l10n.atRiskLower,
    GoalScheduleStatus.offTrack => l10n.offTrackLower,
  };
}

/// Localized label for a quantitative goal's status (model getter stays
/// English for logic and tests).
String goalStatusLabel(BuildContext context, GoalStatus status) {
  final l10n = context.l10n;
  return switch (status) {
    GoalStatus.active => l10n.active,
    GoalStatus.completed => l10n.completed,
  };
}

/// Localized name for a recurrence period value ('day', 'week', 'month').
String periodLabel(BuildContext context, String value) {
  final l10n = context.l10n;
  return switch (value) {
    'day' => l10n.daily,
    'week' => l10n.weekly,
    'month' => l10n.monthly,
    _ => value,
  };
}
