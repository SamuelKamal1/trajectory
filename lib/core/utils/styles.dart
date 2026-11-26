import 'package:material_ui/material_ui.dart';

/// Text styles resolved against the current theme so they stay legible in
/// both light and dark mode. Colors come from the active [ColorScheme].
abstract class Styles {
  static TextStyle textStyle26(BuildContext context) => TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w900,
    color: Theme.of(context).colorScheme.primary,
  );

  static TextStyle textStyle18(BuildContext context) => TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.bold,
    color: Theme.of(context).colorScheme.onSurface,
  );

  static TextStyle textStyle16(BuildContext context) => TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: Theme.of(context).colorScheme.onSurfaceVariant,
  );

  static TextStyle textStyle14(BuildContext context) => TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.bold,
    color: Theme.of(context).colorScheme.onSurface,
  );

  static TextStyle textStyle12(BuildContext context) => TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: Theme.of(context).colorScheme.onSurfaceVariant,
  );
}
