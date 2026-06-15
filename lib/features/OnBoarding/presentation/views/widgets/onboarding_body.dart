import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:trajectory/core/utils/app_router.dart';
import 'package:trajectory/features/OnBoarding/model/onboarding_model.dart';
import 'package:trajectory/features/OnBoarding/presentation/manager/onboarding_prefs.dart';
import 'package:trajectory/features/OnBoarding/presentation/views/widgets/onboarding_next_button.dart';
import 'package:trajectory/features/OnBoarding/presentation/views/widgets/onboarding_screen.dart';

class OnBoardingBody extends StatefulWidget {
  const OnBoardingBody({super.key});

  @override
  State<OnBoardingBody> createState() => _OnBoardingBodyState();
}

class _OnBoardingBodyState extends State<OnBoardingBody> {
  final PageController _controller = PageController();
  int _currentIndex = 0;
  final List<OnBoardingModel> onboardingData = [
    OnBoardingModel(
      imageUrl: 'assets/images/onboarding1.webp',
      title: 'Welcome to Trajectory',
      description: 'Your journey to success starts here.',
    ),
    OnBoardingModel(
      imageUrl: 'assets/images/onboarding2.webp',
      title: 'Track Your Progress',
      description: 'Monitor your growth and achievements.',
    ),
    OnBoardingModel(
      imageUrl: 'assets/images/onboarding3.webp',
      title: 'Achieve Your Goals',
      description: 'Set targets and reach new heights.',
    ),
  ];

  Future<void> _finishOnBoarding() async {
    await OnboardingPrefs.setOnboardingSeen();
    if (!mounted) return;
    GoRouter.of(context).go(AppRouter.kHome);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _controller,
              itemCount: onboardingData.length,
              onPageChanged: (index) => setState(() => _currentIndex = index),
              itemBuilder: (context, index) {
                return OnBoardingScreen(onboardingData: onboardingData[index]);
              },
            ),
          ),
          OnBoardingNextButton(
            isLast: _currentIndex == onboardingData.length - 1,
            onNext: () {
              if (_currentIndex < onboardingData.length - 1) {
                _controller.nextPage(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                );
              } else {
                _finishOnBoarding();
              }
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
