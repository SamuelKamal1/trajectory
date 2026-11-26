import 'package:trajectory/core/notifications/notification_service.dart';
import 'dart:ui' show Locale;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists the user's language choice: follow the phone (default),
/// English, or Arabic. State is null for "system default".
class LocaleCubit extends Cubit<Locale?> {
  LocaleCubit() : super(null);

  static const _key = 'locale';

  static const supported = [Locale('en'), Locale('ar')];

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_key);
    emit(code == null ? null : Locale(code));
  }

  Future<void> setLocale(Locale? locale) async {
    emit(locale);
    final prefs = await SharedPreferences.getInstance();
    if (locale == null) {
      await prefs.remove(_key);
    } else {
      await prefs.setString(_key, locale.languageCode);
    }
    await notificationService.syncOnLaunch();
  }
}
