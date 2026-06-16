import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:trajectory/constant.dart';

class ShellScaffold extends StatelessWidget {
  const ShellScaffold({super.key, required this.navigationShell});

  /// The shell provided by [StatefulShellRoute] that carries the active branch.
  final StatefulNavigationShell navigationShell;

  void _onDestinationSelected(int index) {
    // goBranch keeps the branch's internal navigation stack intact.
    // initialLocation: true resets the branch to its root when re-tapping
    // the already-active tab — common UX expectation (like Instagram).
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: navigationShell, // renders the active branch's page tree
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: _onDestinationSelected,
        backgroundColor: Colors.transparent,
        indicatorColor: primaryColor.withValues(alpha: 0.15),
        destinations: [
          NavigationDestination(
            selectedIcon: Icon(Icons.home_rounded, color: primaryColor),
            icon: Icon(Icons.home_outlined, color: primaryColor),
            label: 'Home',
          ),
          NavigationDestination(
            selectedIcon: Icon(Icons.flag_rounded, color: primaryColor),
            icon: Icon(Icons.flag_outlined, color: primaryColor),
            label: 'Goals',
          ),
          NavigationDestination(
            selectedIcon: Icon(Icons.check_circle, color: primaryColor),
            icon: Icon(Icons.check_circle_outlined, color: primaryColor),
            label: 'Daily Actions',
          ),
          NavigationDestination(
            selectedIcon: Icon(Icons.settings_rounded, color: primaryColor),
            icon: Icon(Icons.settings_outlined, color: primaryColor),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
