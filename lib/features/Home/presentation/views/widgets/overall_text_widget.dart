import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:trajectory/constant.dart';

class OverallText extends StatelessWidget {
  const OverallText({
    super.key,
    required this.onTrackCount,
    required this.atRiskCount,
    required this.offTrackCount,
    required this.completedCount,
  });

  final int onTrackCount;
  final int atRiskCount;
  final int offTrackCount;
  final int completedCount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.l10n.onTrack),
            const SizedBox(height: 10),
            Text(context.l10n.atRisk),
            const SizedBox(height: 10),
            Text(context.l10n.offTrack),
            const SizedBox(height: 10),
            Text(context.l10n.completed),
          ],
        ),
        const SizedBox(width: 70),
        Column(
          children: [
            Text('$onTrackCount', style: TextStyle(color: primaryColor)),
            const SizedBox(height: 10),
            Text('$atRiskCount', style: TextStyle(color: Colors.orange)),
            const SizedBox(height: 10),
            Text('$offTrackCount', style: TextStyle(color: Colors.red)),
            const SizedBox(height: 10),
            Text('$completedCount', style: TextStyle(color: Colors.green)),
          ],
        ),
      ],
    );
  }
}
