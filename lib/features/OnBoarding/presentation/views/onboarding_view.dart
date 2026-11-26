import 'package:flutter/material.dart';
import 'package:trajectory/features/OnBoarding/presentation/views/widgets/onboarding_body.dart';

class OnBoardingView extends StatelessWidget {
  const OnBoardingView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: OnBoardingBody());
  }
}
