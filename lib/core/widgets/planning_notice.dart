import 'package:material_ui/material_ui.dart';
import 'planning_style.dart';

/// Shared inline and transient planning conflict treatment, not a status change.
class PlanningNotice extends StatelessWidget {
  const PlanningNotice({super.key, required this.message, this.title});
  final String message;
  final String? title;
  @override
  Widget build(BuildContext c) {
    final accent = PlanningStyle.accent(c);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: .07),
        border: Border.fromBorderSide(PlanningStyle.border(c)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.event_busy_outlined, size: 22, color: accent),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: TextStyle(
                      color: Theme.of(c).colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                Text(
                  message,
                  style: TextStyle(
                    color: Theme.of(c).colorScheme.onSurface,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static void show(BuildContext c, String message) {
    ScaffoldMessenger.of(c).showSnackBar(
      SnackBar(
        backgroundColor: Theme.of(c).colorScheme.surface,
        behavior: SnackBarBehavior.floating,
        shape: PlanningStyle.shape(c),
        duration: const Duration(seconds: 6),
        content: PlanningNotice(message: message),
      ),
    );
  }
}
