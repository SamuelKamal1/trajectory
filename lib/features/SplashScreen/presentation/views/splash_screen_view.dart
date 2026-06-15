import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/app_router.dart';
import 'package:trajectory/features/OnBoarding/presentation/manager/onboarding_prefs.dart';
import 'package:trajectory/features/SplashScreen/presentation/views/widgets/splash_logo.dart';

class SplashScreenView extends StatelessWidget {
  const SplashScreenView({super.key});

  @override
  Widget build(BuildContext context) {
    Future.delayed(const Duration(seconds: 3), () {
      if(!context.mounted) return;

      final bool seen = OnboardingPrefs.hasSeenOnboarding();
      GoRouter.of(context).go(
        seen ? AppRouter.kHome : AppRouter.kOnBoarding,
      );
    });
    return Scaffold(backgroundColor: primaryColor,body: const SplashLogo());
  }
}
