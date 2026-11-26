import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/image_cache.dart';
import 'package:trajectory/core/utils/app_router.dart';
import 'package:trajectory/features/OnBoarding/presentation/manager/onboarding_prefs.dart';
import 'package:trajectory/features/SplashScreen/presentation/views/widgets/splash_logo.dart';

class SplashScreenView extends StatefulWidget {
  const SplashScreenView({super.key});

  @override
  State<SplashScreenView> createState() => _SplashScreenViewState();
}

class _SplashScreenViewState extends State<SplashScreenView> {
  bool _preparationStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_preparationStarted) return;
    _preparationStarted = true;
    _prepareApp();
  }

  Future<void> _prepareApp() async {
    await Future.wait([
      AppImageCache.preload(context),
      Future<void>.delayed(const Duration(seconds: 3)),
    ]);

    if (!mounted) return;
    final bool seen = OnboardingPrefs.hasSeenOnboarding();
    GoRouter.of(context).go(seen ? AppRouter.kHome : AppRouter.kOnBoarding);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(backgroundColor: primaryColor, body: const SplashLogo());
  }
}
