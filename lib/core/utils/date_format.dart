/// Shared date formatting for the app.
///
/// Dates render with an abbreviated month ("Nov 23, 2026") instead of the
/// long ISO form ("2026-11-23"). The shorter text, together with the
/// ellipsized layouts that use it, fixes the date overflow seen on narrow
/// phone screens.
library;

import 'package:intl/intl.dart';

const _abbreviatedMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Formats [date] as "Nov 23, 2026" in English, or with the equivalent
/// abbreviated month in [locale] when one is provided (e.g. Arabic).
/// Non-English locales need their intl date symbols initialized first
/// (done at app startup and in tests).
String formatShortDate(DateTime date, {String? locale}) {
  if (locale == null || locale == 'en') {
    return '${_abbreviatedMonths[date.month - 1]} ${date.day}, ${date.year}';
  }
  return DateFormat.yMMMd(locale).format(date);
}

/// Full Egyptian Arabic month names for the Home date. Display only; stored
/// dates and the separate short-date formatter are unchanged.
const _arabicHeaderMonths = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

/// Home date follows the active app language: English Jan-Dec, full Arabic.
String formatHeaderDate(DateTime date, {String locale = 'en'}) {
  final arabic = locale.split(RegExp('[-_]')).first == 'ar';
  final month = (arabic
      ? _arabicHeaderMonths
      : _abbreviatedMonths)[date.month - 1];
  return arabic ? '${date.day} $month' : '$month ${date.day}';
}
