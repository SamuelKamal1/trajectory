import 'package:flutter/material.dart';
import 'package:trajectory/constant.dart';

class AppNavigationBar extends StatelessWidget {
  const AppNavigationBar({super.key});

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      backgroundColor: Colors.transparent,
      indicatorColor: primaryColor.withValues(alpha: 0.15),
      destinations: [
        NavigationDestination(
          selectedIcon: Icon(Icons.home_rounded, color: primaryColor),
          icon: Icon(Icons.home_outlined, color: primaryColor),
          label: 'Home',
        ),
        NavigationDestination(
          selectedIcon: Icon(Icons.track_changes_rounded, color: primaryColor),
          icon: Icon(Icons.track_changes_outlined, color: primaryColor),
          label: 'Goals',
        ),
        NavigationDestination(
          selectedIcon: Icon(Icons.task_alt, color: primaryColor),
          icon: Icon(Icons.task_alt_outlined, color: primaryColor),
          label: 'Daily Actions',
        ),
        NavigationDestination(
          selectedIcon: Icon(Icons.settings_rounded, color: primaryColor),
          icon: Icon(Icons.settings_outlined, color: primaryColor),
          label: 'Settings',
        ),
      ],
    );
  }
}
