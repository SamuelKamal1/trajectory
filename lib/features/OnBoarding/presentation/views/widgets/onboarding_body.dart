import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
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
  late final List<OnBoardingModel> onboardingData;
  late final OnboardingCubit _cubit;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final l10n = context.l10n;
    onboardingData = [
      OnBoardingModel(
        imageUrl: AppImageCache.onboardingAssets[0],
        title: l10n.onboardingWelcomeTitle,
        description: l10n.onboardingWelcomeDesc,
      ),
      OnBoardingModel(
        imageUrl: AppImageCache.onboardingAssets[1],
        title: l10n.onboardingTrackTitle,
        description: l10n.onboardingTrackDesc,
      ),
      OnBoardingModel(
        imageUrl: AppImageCache.onboardingAssets[2],
        title: l10n.onboardingAchieveTitle,
        description: l10n.onboardingAchieveDesc,
      ),
    ];
    _cubit = OnboardingCubit(itemCount: onboardingData.length);
  }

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
