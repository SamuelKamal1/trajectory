import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/utils/styles.dart';
import 'package:trajectory/features/OnBoarding/model/onboarding_model.dart';
import 'package:trajectory/features/OnBoarding/presentation/views/widgets/onboarding_image.dart';
import 'package:trajectory/features/OnBoarding/presentation/views/widgets/onboarding_text.dart';

class OnBoardingScreen extends StatelessWidget {
  const OnBoardingScreen({super.key, required this.onboardingData});

  final OnBoardingModel onboardingData;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Column(
          children: [
            const Spacer(),
            OnBoardingImage(onboardingData: onboardingData),
            const SizedBox(height: 16),
            OnBoardingText(
              text: onboardingData.title,
              style: Styles.textStyle26(context),
            ),
            OnBoardingText(
              text: onboardingData.description,
              style: Styles.textStyle16(context),
            ),
            const SizedBox(height: 16),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}
