import 'package:go_router/go_router.dart';
import 'package:trajectory/features/SplashScreen/presentation/views/splash_screen_view.dart';

abstract class AppRouter {
  static final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (context, state) => const SplashScreenView()),
    ],
  );
}
