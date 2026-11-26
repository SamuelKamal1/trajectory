import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/utils/image_cache.dart';
import 'package:trajectory/features/OnBoarding/model/onboarding_model.dart';

class OnBoardingImage extends StatefulWidget {
  const OnBoardingImage({super.key, required this.onboardingData});

  final OnBoardingModel onboardingData;

  @override
  State<OnBoardingImage> createState() => _OnBoardingImageState();
}

class _OnBoardingImageState extends State<OnBoardingImage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _animation = Tween<double>(
      begin: 0,
      end: -15,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _animation.value),
          child: child,
        );
      },
      animation: _animation,
      child: Image(
        image: AppImageCache.asset(widget.onboardingData.imageUrl),
        height: MediaQuery.of(context).size.height * 0.4,
        width: MediaQuery.of(context).size.width * 0.8,
        fit: BoxFit.contain,
      ),
    );
  }
}
