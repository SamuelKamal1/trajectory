import 'package:flutter/material.dart';
import 'package:trajectory/features/Home/presentation/views/widgets/overall_box_widget.dart';
import 'package:trajectory/features/Home/presentation/views/widgets/welcome_widget.dart';

class HomeBody extends StatelessWidget {
  const HomeBody({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Column(
              children: [
                const WelcomeWidget(),
                const SizedBox(height: 20),
                const OverallBox(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}