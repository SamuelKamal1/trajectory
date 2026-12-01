import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';

/// Chooses whether a habit runs indefinitely or stops on a date.
///
/// Ongoing is the default so a habit never asks for an end date it does not
/// need; picking a date reveals the end date field below it.
class HabitEndModeField extends StatelessWidget {
  const HabitEndModeField({
    super.key,
    required this.ongoing,
    required this.onChanged,
  });

  final bool ongoing;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          ChoiceChip(
            label: Text(context.l10n.ongoing),
            selected: ongoing,
            onSelected: (_) => onChanged(true),
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            label: Text(context.l10n.endDate),
            selected: !ongoing,
            onSelected: (_) => onChanged(false),
          ),
        ],
      ),
    );
  }
}
