import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:trajectory/core/utils/app_router.dart';
import 'package:trajectory/features/OnBoarding/model/onboarding_model.dart';
import 'package:trajectory/features/OnBoarding/presentation/manager/onboarding_prefs.dart';
import 'package:trajectory/features/OnBoarding/presentation/bloc/onboarding_cubit.dart';
import 'package:trajectory/features/OnBoarding/presentation/bloc/onboarding_state.dart';
import 'package:trajectory/features/OnBoarding/presentation/views/widgets/onboarding_next_button.dart';
import 'package:trajectory/features/OnBoarding/presentation/views/widgets/onboarding_screen.dart';
import 'package:trajectory/core/utils/image_cache.dart';

class OnBoardingBody extends StatefulWidget {
  const OnBoardingBody({super.key});

  @override
  State<OnBoardingBody> createState() => _OnBoardingBodyState();
}

class _OnBoardingBodyState extends State<OnBoardingBody> {
  final PageController _controller = PageController();
  final List<OnBoardingModel> onboardingData = [
    OnBoardingModel(
      imageUrl: AppImageCache.onboardingAssets[0],
      title: 'Welcome to Trajectory',
      description: 'Your journey to success starts here.',
    ),
    OnBoardingModel(
      imageUrl: AppImageCache.onboardingAssets[1],
      title: 'Track Your Progress',
      description: 'Monitor your growth and achievements.',
    ),
    OnBoardingModel(
      imageUrl: AppImageCache.onboardingAssets[2],
      title: 'Achieve Your Goals',
      description: 'Set targets and reach new heights.',
    ),
  ];
  late final OnboardingCubit _cubit = OnboardingCubit(
    itemCount: onboardingData.length,
  );

  Future<void> _finishOnBoarding() async {
    await OnboardingPrefs.setOnboardingSeen();
    if (!mounted) return;
    GoRouter.of(context).go(AppRouter.kHome);
  }

  @override
  void dispose() {
    _controller.dispose();
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<OnboardingCubit, OnboardingState>(
      bloc: _cubit,
      builder: (context, state) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: onboardingData.length,
                onPageChanged: _cubit.setPage,
                itemBuilder: (context, index) {
                  return OnBoardingScreen(
                    onboardingData: onboardingData[index],
                  );
                },
              ),
            ),
            OnBoardingNextButton(
              isLast: _cubit.isLastPage,
              onNext: () {
                if (!_cubit.isLastPage) {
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
      ),
    );
  }
}
