import 'package:go_router/go_router.dart';
import 'package:trajectory/features/Home/presentation/views/home_view.dart';
import 'package:trajectory/features/OnBoarding/presentation/views/onboarding_view.dart';
// import 'package:trajectory/features/OnBoarding/presentation/views/onboarding_view.dart';
import 'package:trajectory/features/SplashScreen/presentation/views/splash_screen_view.dart';

abstract class AppRouter {
  static const kOnBoarding = '/onboarding';
  static const kHome = '/home';

  static final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (context, state) => const SplashScreenView()),
      GoRoute(path: kOnBoarding, builder: (context, state) => const OnBoardingView()),
      GoRoute(path: kHome, builder: (context, state) => const HomeView()),
    ],
  );
}
