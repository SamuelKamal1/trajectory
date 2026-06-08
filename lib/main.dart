import 'package:flutter/material.dart';
import 'package:trajectory/features/SplashScreen/presentation/views/splash_screen_view.dart';

void main() {
  runApp(const TrajectoryApp());
}
class TrajectoryApp extends StatelessWidget {
  const TrajectoryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: const SplashScreenView(),
      ),
    );
  }
}