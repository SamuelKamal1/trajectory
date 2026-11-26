import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/notifications/reminder_permission_setup.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goal_completion_listener.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:go_router/go_router.dart';
import 'package:trajectory/constant.dart';

class ShellScaffold extends StatelessWidget {
  const ShellScaffold({
    super.key,
    required this.navigationShell,
    this.permissionSetup,
  });

  /// The shell provided by [StatefulShellRoute] that carries the active branch.
  final StatefulNavigationShell navigationShell;
  final ReminderPermissionSetup? permissionSetup;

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
    return ReminderPermissionGate(
      setup: permissionSetup,
      child: GoalCompletionListener(
        child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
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
              label: context.l10n.navHome,
            ),
            NavigationDestination(
              selectedIcon: Icon(Icons.flag_rounded, color: primaryColor),
              icon: Icon(Icons.flag_outlined, color: primaryColor),
              label: context.l10n.navGoals,
            ),
            NavigationDestination(
              selectedIcon: Icon(Icons.check_circle, color: primaryColor),
              icon: Icon(Icons.check_circle_outlined, color: primaryColor),
              label: context.l10n.navDailyActions,
            ),
            NavigationDestination(
              selectedIcon: Icon(Icons.settings_rounded, color: primaryColor),
              icon: Icon(Icons.settings_outlined, color: primaryColor),
              label: context.l10n.navSettings,
            ),
          ],
        ),
        ),
      ),
    );
  }
}
