import 'package:flutter/material.dart';
import 'package:trajectory/features/SplashScreen/presentation/views/widgets/splash_logo.dart';

class SplashScreenView extends StatelessWidget {
  const SplashScreenView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: SplashLogo());
  }
}
