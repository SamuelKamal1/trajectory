import 'package:flutter/widgets.dart';
import 'number_format.dart';

/// Display-only conversions. Stored quantities and unit history never change.
/// Factors: BIPM SI Brochure concise summary, tables 3 and 4.
/// https://www.bipm.org/documents/20126/41483022/SI-Brochure-9-concise-EN.pdf
String quantityDisplay(BuildContext context, double value, String unit) {
  return quantityLabel(
    value,
    unit,
    arabic: Localizations.localeOf(context).languageCode == 'ar',
  );
}

String quantityLabel(double value, String unit, {bool arabic = false}) {
  final key = unit.trim().toLowerCase();
  double factor = 1;
  String converted = unit;
  if (value > 0 && value != value.roundToDouble()) {
    if ([
      'km',
      'kilometer',
      'kilometers',
      'kilometre',
      'kilometres',
      'كم',
      'كيلومتر',
    ].contains(key)) {
      factor = 1000;
      converted = arabic ? 'متر' : 'm';
    } else if ([
      'kg',
      'kilogram',
      'kilograms',
      'كجم',
      'كيلوجرام',
    ].contains(key)) {
      factor = 1000;
      converted = arabic ? 'جرام' : 'g';
    } else if ([
      'l',
      'liter',
      'liters',
      'litre',
      'litres',
      'لتر',
    ].contains(key)) {
      factor = 1000;
      converted = arabic ? 'ملليلتر' : 'mL';
    } else if (['hour', 'hours', 'hr', 'ساعة', 'ساعات'].contains(key)) {
      factor = 3600;
      converted = arabic ? 'ثانية' : 's';
    } else if (['minute', 'minutes', 'min', 'دقيقة', 'دقائق'].contains(key)) {
      factor = 60;
      converted = arabic ? 'ثانية' : 's';
    }
  }
  var amount = value * factor;
  if ((converted == 's' || converted == 'ثانية') &&
      (amount - amount.round()).abs() > .000001) {
    amount *= 1000;
    converted = arabic ? 'مللي ثانية' : 'ms';
  }
  final nouns = <String, List<String>>{
    // Time units are stored as English words ('minutes' when a habit has a
    // session duration). Without an entry here Arabic screens printed the
    // English unit next to a Latin number, which also read in the wrong order
    // in an RTL line.
    'minute': ['minute', 'minutes', 'دقيقة', 'دقائق'],
    'minutes': ['minute', 'minutes', 'دقيقة', 'دقائق'],
    'min': ['minute', 'minutes', 'دقيقة', 'دقائق'],
    'دقيقة': ['minute', 'minutes', 'دقيقة', 'دقائق'],
    'دقائق': ['minute', 'minutes', 'دقيقة', 'دقائق'],
    'hour': ['hour', 'hours', 'ساعة', 'ساعات'],
    'hours': ['hour', 'hours', 'ساعة', 'ساعات'],
    'hr': ['hour', 'hours', 'ساعة', 'ساعات'],
    'ساعة': ['hour', 'hours', 'ساعة', 'ساعات'],
    'ساعات': ['hour', 'hours', 'ساعة', 'ساعات'],
    'page': ['page', 'pages', 'صفحة', 'صفحات'],
    'pages': ['page', 'pages', 'صفحة', 'صفحات'],
    'صفحة': ['page', 'pages', 'صفحة', 'صفحات'],
    'صفحات': ['page', 'pages', 'صفحة', 'صفحات'],
    'question': ['question', 'questions', 'سؤال', 'أسئلة'],
    'questions': ['question', 'questions', 'سؤال', 'أسئلة'],
    'سؤال': ['question', 'questions', 'سؤال', 'أسئلة'],
    'أسئلة': ['question', 'questions', 'سؤال', 'أسئلة'],
    'session': ['session', 'sessions', 'جلسة', 'جلسات'],
    'sessions': ['session', 'sessions', 'جلسة', 'جلسات'],
    'lesson': ['lesson', 'lessons', 'درس', 'دروس'],
    'lessons': ['lesson', 'lessons', 'درس', 'دروس'],
    'درس': ['lesson', 'lessons', 'درس', 'دروس'],
    'دروس': ['lesson', 'lessons', 'درس', 'دروس'],
  };
  for (final row in [
    ['exercise', 'exercises', 'تمرين', 'تمارين'],
    ['chapter', 'chapters', 'فصل', 'فصول'],
    ['word', 'words', 'كلمة', 'كلمات'],
  ]) {
    for (final alias in row) {
      nouns[alias] = row;
    }
  }
  nouns['اسئلة'] = nouns['questions']!;
  final noun = nouns[key];
  if (noun != null && factor == 1) {
    converted = arabic
        ? noun[amount >= 3 && amount <= 10 && amount == amount.roundToDouble()
              ? 3
              : 2]
        : noun[amount <= 1 ? 0 : 1];
  }
  final number = amount > 0 && amount.round() == 0
      ? (arabic ? 'أقل من ١' : 'Less than 1')
      : formatQuantity(amount);
  return '$number $converted'.trim();
}
