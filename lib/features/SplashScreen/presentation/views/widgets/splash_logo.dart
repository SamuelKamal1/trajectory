import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/features/SplashScreen/presentation/views/widgets/logo_image.dart';
import 'package:trajectory/features/SplashScreen/presentation/views/widgets/logo_text.dart';

class SplashLogo extends StatelessWidget {
  const SplashLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: primaryColor,
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          LogoImage(),
          const SizedBox(height: 8),
          LogoText(),
        ],
      ),
    );
  }
}