import 'package:material_ui/material_ui.dart';

abstract class PlanningStyle {
  static Color accent(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light
      ? const Color(0xFF006B64)
      : const Color(0xFF66E0D4);
  static BorderSide border(BuildContext context) => BorderSide(
    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: .14),
  );
  static RoundedRectangleBorder shape(BuildContext context) =>
      RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: border(context),
      );
  static InputDecoration input(BuildContext context, String label) =>
      InputDecoration(
        labelText: label,
        labelStyle: TextStyle(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: border(context),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: border(context),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: accent(context), width: 1.5),
        ),
      );
  static ButtonStyle button(BuildContext context) => FilledButton.styleFrom(
    backgroundColor: accent(context),
    foregroundColor: Theme.of(context).brightness == Brightness.light
        ? Colors.white
        : const Color(0xFF003833),
    minimumSize: const Size(0, 48),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
  );
}
