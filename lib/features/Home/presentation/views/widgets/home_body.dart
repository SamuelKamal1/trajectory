import 'package:flutter/material.dart';
import 'package:trajectory/core/widgets/app_navigation_bar.dart';

class HomeBody extends StatelessWidget {
  const HomeBody({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Expanded(child: Center(child: Text('Home'))),
        AppNavigationBar(),
      ],
    );
  }
}
