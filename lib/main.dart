import 'package:flutter/material.dart';
import 'package:trajectory/core/utils/app_router.dart';
import 'package:trajectory/features/OnBoarding/presentation/manager/onboarding_prefs.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await OnboardingPrefs.init();

  final bool seenOnboarding = OnboardingPrefs.hasSeenOnboarding();

  runApp(const TrajectoryApp());
}

class TrajectoryApp extends StatelessWidget {
  const TrajectoryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(routerConfig: AppRouter.router);
  }
}
