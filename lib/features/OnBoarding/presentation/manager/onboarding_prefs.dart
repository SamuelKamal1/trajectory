import 'package:shared_preferences/shared_preferences.dart';

class OnboardingPrefs {
  static SharedPreferences? _prefs;

  static Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  static Future<void> setOnboardingSeen() async {
    await _prefs!.setBool('onboardingSeen', true);
  }

  static bool hasSeenOnboarding() {
    return _prefs?.getBool('onboardingSeen') ?? false;
  }
}
