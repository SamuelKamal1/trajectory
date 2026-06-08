import 'package:flutter/material.dart';

class LogoText extends StatelessWidget {
  const LogoText({super.key});

  @override
  Widget build(BuildContext context) {
    return const Text(
      "Trajectory",
      textAlign: TextAlign.center,
      style: TextStyle(
        fontWeight: FontWeight.w900,
        fontSize: 24,
        color: Colors.white,
        shadows: [
          Shadow(color: Colors.black26, offset: Offset.zero, blurRadius: 4),
        ],
      ),
    );
  }
}
