import 'package:material_ui/material_ui.dart';

class AppImageCache {
  AppImageCache._();

  static const String logoAsset = 'assets/images/trajectory_logo.webp';
  static const String goalsAsset = 'assets/images/goals.webp';
  static const List<String> onboardingAssets = [
    'assets/images/onboarding1.webp',
    'assets/images/onboarding2.webp',
    'assets/images/onboarding3.webp',
  ];

  static ImageProvider<Object> asset(String path) => AssetImage(path);

  static Future<void> preload(BuildContext context) async {
    final assets = <String>[logoAsset, goalsAsset, ...onboardingAssets];
    await Future.wait(
      assets.map((asset) => precacheImage(AssetImage(asset), context)),
    );
  }
}
