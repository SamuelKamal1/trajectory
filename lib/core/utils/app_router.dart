import 'package:go_router/go_router.dart';
import 'package:trajectory/features/DailyActions/presentation/views/daily_actions_view.dart';
import 'package:trajectory/features/Goals/presentation/views/goals_details_views.dart';
import 'package:trajectory/features/Goals/presentation/views/goals_views.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Home/presentation/views/home_view.dart';
import 'package:trajectory/features/OnBoarding/presentation/views/onboarding_view.dart';
import 'package:trajectory/features/Settings/presentation/views/settings_view.dart';
import 'package:trajectory/features/SplashScreen/presentation/views/splash_screen_view.dart';
import 'package:trajectory/core/navigation/shell_scaffold.dart';

abstract class AppRouter {
  // ── Top-level routes ──────────────────────────────────────────────────────
  static const kSplash = '/';
  static const kOnBoarding = '/onboarding';
  static const kDetails = '/details';

  // ── Shell (tab) routes ────────────────────────────────────────────────────
  // Each branch root must start with '/'.
  static const kHome = '/home';
  static const kGoals = '/goals';
  static const kDailyActions = '/daily-actions';
  static const kSettings = '/settings';

  static final router = GoRouter(
    initialLocation: kSplash,
    routes: [
      // ── Splash, onboarding & details (no bottom bar) ──────────────────────
      GoRoute(
        path: kSplash,
        builder: (context, state) => const SplashScreenView(),
      ),
      GoRoute(
        path: kOnBoarding,
        builder: (context, state) => const OnBoardingView(),
      ),
      GoRoute(
        path: kDetails,
        builder: (context, state) =>
            GoalsDetailsView(goal: state.extra as Goal?),
      ),

      // ── Persistent shell with bottom NavigationBar ───────────────────────
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            ShellScaffold(navigationShell: navigationShell),
        branches: [
          // Branch 0 — Home
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: kHome,
                builder: (context, state) => const HomeView(),
              ),
            ],
          ),

          // Branch 1 — Goals
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: kGoals,
                builder: (context, state) => const GoalsView(),
              ),
            ],
          ),

          // Branch 2 — Daily Actions
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: kDailyActions,
                builder: (context, state) => const DailyActionsView(),
              ),
            ],
          ),

          // Branch 3 — Settings
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: kSettings,
                builder: (context, state) => const SettingsView(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
