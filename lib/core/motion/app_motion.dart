import 'package:material_ui/material_ui.dart';

/// Shared timing for the app's small motion cues. Every cue is purely
/// visual: it never delays a state change, a tap or a calculation, and it
/// is skipped when the system asks for reduced motion.
abstract class AppMotion {
  static const Duration short = Duration(milliseconds: 200);
  static const Duration medium = Duration(milliseconds: 350);

  /// True when the system "remove animations" / reduce-motion setting is on.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [d], or zero when motion is reduced.
  static Duration of(BuildContext context, Duration d) =>
      reduced(context) ? Duration.zero : d;
}
