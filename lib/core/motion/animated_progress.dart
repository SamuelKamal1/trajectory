import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/motion/app_motion.dart';

/// Eases a progress value to its new number when it changes. The first
/// frame already shows the real value, so nothing animates on load and the
/// number is never wrong for longer than one short ease.
class AnimatedProgress extends StatelessWidget {
  const AnimatedProgress({
    super.key,
    required this.value,
    required this.builder,
  });

  final double value;
  final Widget Function(BuildContext context, double value) builder;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value),
      duration: AppMotion.of(context, AppMotion.medium),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => builder(context, v),
    );
  }
}
